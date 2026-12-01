import hashlib
import hmac
import re
import secrets

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.database import get_db
from app.models import Utilisateur
from app.schemas import (
    ConnexionRequest,
    InscriptionRequest,
    UtilisateurResponse,
)

router = APIRouter(prefix="/auth", tags=["Authentification"])
_EMAIL_PATTERN = re.compile(r"^[^@\s]+@[^@\s]+\.[^@\s]+$")
_HASH_ITERATIONS = 600_000


def _hachage_mot_de_passe(mot_de_passe: str, sel: str) -> str:
    return hashlib.pbkdf2_hmac(
        "sha256",
        mot_de_passe.encode("utf-8"),
        bytes.fromhex(sel),
        _HASH_ITERATIONS,
    ).hex()


def _valider_identifiants(email: str, mot_de_passe: str) -> str:
    email_normalise = email.strip().lower()
    if not _EMAIL_PATTERN.fullmatch(email_normalise):
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
            detail="Saisissez une adresse e-mail valide.",
        )
    if len(mot_de_passe) < 8:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
            detail="Le mot de passe doit contenir au moins 8 caractères.",
        )
    return email_normalise


@router.post(
    "/register",
    response_model=UtilisateurResponse,
    status_code=status.HTTP_201_CREATED,
)
def creer_compte(payload: InscriptionRequest, db: Session = Depends(get_db)):
    email = _valider_identifiants(payload.email, payload.mot_de_passe)
    nom = payload.nom.strip()
    prenom = payload.prenom.strip()
    if not nom or not prenom:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
            detail="Le nom et le prénom sont obligatoires.",
        )
    if db.query(Utilisateur).filter(Utilisateur.email == email).first():
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Un compte avec cette adresse e-mail existe déjà.",
        )

    sel = secrets.token_hex(16)
    utilisateur = Utilisateur(
        nom=nom,
        prenom=prenom,
        email=email,
        password_salt=sel,
        password_hash=_hachage_mot_de_passe(payload.mot_de_passe, sel),
    )
    db.add(utilisateur)
    try:
        db.commit()
    except IntegrityError:
        db.rollback()
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Un compte avec cette adresse e-mail existe déjà.",
        )
    db.refresh(utilisateur)
    return utilisateur


@router.post("/login", response_model=UtilisateurResponse)
def connecter(payload: ConnexionRequest, db: Session = Depends(get_db)):
    email = _valider_identifiants(payload.email, payload.mot_de_passe)
    utilisateur = (
        db.query(Utilisateur).filter(Utilisateur.email == email).first()
    )
    mot_de_passe_valide = (
        utilisateur is not None
        and hmac.compare_digest(
            utilisateur.password_hash,
            _hachage_mot_de_passe(payload.mot_de_passe, utilisateur.password_salt),
        )
    )
    if not mot_de_passe_valide:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Adresse e-mail ou mot de passe incorrect.",
        )
    return utilisateur

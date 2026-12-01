import unittest

from fastapi import HTTPException
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker

from app.database import Base
from app.models import Utilisateur
from app.routers.auth import connecter, creer_compte
from app.schemas import ConnexionRequest, InscriptionRequest


class AuthRouteTests(unittest.TestCase):
    def setUp(self):
        self.engine = create_engine("sqlite://")
        Base.metadata.create_all(bind=self.engine)
        self.session = sessionmaker(bind=self.engine)()

    def tearDown(self):
        self.session.close()
        self.engine.dispose()

    def test_registered_account_can_log_in_with_normalized_email(self):
        account = creer_compte(
            InscriptionRequest(
                nom="Dupont",
                prenom="Camille",
                email="  Test@Example.com ",
                mot_de_passe="motdepasse123",
            ),
            self.session,
        )

        authenticated = connecter(
            ConnexionRequest(
                email="TEST@example.com",
                mot_de_passe="motdepasse123",
            ),
            self.session,
        )

        stored = self.session.query(Utilisateur).one()
        self.assertEqual(account.email, "test@example.com")
        self.assertEqual(authenticated.id, account.id)
        self.assertNotEqual(stored.password_hash, "motdepasse123")

    def test_duplicate_account_and_wrong_password_are_rejected(self):
        payload = InscriptionRequest(
            nom="Dupont",
            prenom="Camille",
            email="test@example.com",
            mot_de_passe="motdepasse123",
        )
        creer_compte(payload, self.session)

        with self.assertRaises(HTTPException) as duplicate:
            creer_compte(payload, self.session)
        self.assertEqual(duplicate.exception.status_code, 409)

        with self.assertRaises(HTTPException) as invalid_password:
            connecter(
                ConnexionRequest(
                    email="test@example.com",
                    mot_de_passe="motdepasse456",
                ),
                self.session,
            )
        self.assertEqual(invalid_password.exception.status_code, 401)


if __name__ == "__main__":
    unittest.main()

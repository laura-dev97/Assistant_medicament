import unittest

from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker

from app.database import Base
from app.models import Medicament
from app.routers.medicaments import ajouter_medicament
from app.schemas import MedicamentCreate


class MedicamentRouteTests(unittest.TestCase):
    def setUp(self):
        self.engine = create_engine("sqlite://")
        Base.metadata.create_all(bind=self.engine)
        self.session = sessionmaker(bind=self.engine)()

    def tearDown(self):
        self.session.close()
        self.engine.dispose()

    def test_repeated_post_returns_the_existing_catalogue_entry(self):
        payload = MedicamentCreate(
            nom=" Amoxicilline 500mg ",
            molecule="Amoxicilline",
            posologie="Selon avis médical",
            effets_secondaires="Rares",
            contre_indications="Allergie",
        )

        first = ajouter_medicament(payload, self.session)
        retry = ajouter_medicament(
            payload.model_copy(
                update={"nom": "amoxicilline 500MG", "molecule": "AMOXICILLINE"}
            ),
            self.session,
        )

        self.assertEqual(first.id, retry.id)
        self.assertEqual(self.session.query(Medicament).count(), 1)
        self.assertEqual(first.nom, "Amoxicilline 500mg")


if __name__ == "__main__":
    unittest.main()

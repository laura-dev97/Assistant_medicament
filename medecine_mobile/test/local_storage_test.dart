import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:medecine_mobile/models/medicament.dart';
import 'package:medecine_mobile/services/auth_service.dart';
import 'package:medecine_mobile/services/local_medicament_storage.dart';
import 'package:medecine_mobile/services/api_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test(
    'le catalogue de médicaments est conservé entre deux chargements',
    () async {
      final stockage = LocalMedicamentStorage();
      final medicament = Medicament(
        id: 12,
        nom: 'Paracétamol',
        molecule: 'Paracétamol',
        posologie: 'Selon avis médical',
        effetsSecondaires: 'Rares',
        contreIndications: 'Insuffisance hépatique sévère',
        sansOrdonnance: true,
        valide: true,
      );

      await stockage.sauvegarder([medicament]);
      final resultat = await stockage.charger();

      expect(resultat, hasLength(1));
      expect(resultat.single.nom, medicament.nom);
      expect(resultat.single.contreIndications, medicament.contreIndications);
      expect(resultat.single.sansOrdonnance, isTrue);
    },
  );

  test(
    'une fiche hors ligne est conservée dans la file de synchronisation',
    () async {
      final stockage = LocalMedicamentStorage();
      final medicament = Medicament(
        id: -1,
        nom: 'Amoxicilline 500mg',
        molecule: 'Amoxicilline',
        posologie: 'Selon avis médical',
        effetsSecondaires: 'Rares',
        contreIndications: 'Allergie',
        sansOrdonnance: false,
        valide: true,
      );

      await stockage.ajouterEnAttente(medicament);

      expect((await stockage.charger()).single.nom, medicament.nom);
      expect((await stockage.chargerEnAttente()).single.id, medicament.id);

      await stockage.retirerDeLaFile(medicament.id);
      expect(await stockage.chargerEnAttente(), isEmpty);
    },
  );

  test(
    'un échec HTTP de création n’est pas transformé en succès local',
    () async {
      final client = MockClient(
        (_) async => http.Response('service indisponible', 503),
      );
      final api = ApiService(client: client);

      await expectLater(
        api.ajouterMedicament(
          nom: 'Amoxicilline',
          molecule: 'Amoxicilline',
          posologie: 'Selon avis médical',
        ),
        throwsA(isA<ApiRequestException>()),
      );

      api.close();
    },
  );

  test('l’inscription et la connexion passent par le serveur', () async {
    final client = MockClient((request) async {
      expect(request.url.path, '/auth/register');
      expect(request.headers['content-type'], contains('application/json'));
      expect(request.body, contains('"email":"test@example.com"'));
      return http.Response(
        '{"email":"test@example.com","nom":"Dupont","prenom":"Camille"}',
        201,
      );
    });
    final auth = AuthService(client: client);

    await auth.creerCompte(
      nom: 'Dupont',
      prenom: 'Camille',
      email: 'test@example.com',
      motDePasse: 'motdepasse123',
    );
    final preferences = await SharedPreferences.getInstance();
    expect(
      preferences.getString('com.assistant_medicament.server_session'),
      'test@example.com',
    );
    expect(await auth.sessionEnCours(), 'test@example.com');
    auth.close();
  });

  test(
    'une connexion valide ouvre la session renvoyée par le serveur',
    () async {
      final client = MockClient((request) async {
        expect(request.url.path, '/auth/login');
        expect(request.body, contains('"email":"test@example.com"'));
        return http.Response('{"email":"test@example.com"}', 200);
      });
      final auth = AuthService(client: client);

      await auth.connecter(
        email: 'TEST@example.com',
        motDePasse: 'motdepasse123',
      );

      expect(await auth.sessionEnCours(), 'test@example.com');
      auth.close();
    },
  );

  test('un échec de connexion serveur ne crée pas de session locale', () async {
    final client = MockClient(
      (_) async => http.Response(
        '{"detail":"Adresse e-mail ou mot de passe incorrect."}',
        401,
      ),
    );
    final auth = AuthService(client: client);

    await expectLater(
      auth.connecter(email: 'test@example.com', motDePasse: 'incorrect'),
      throwsA(
        isA<StateError>().having(
          (error) => error.message,
          'message',
          'Adresse e-mail ou mot de passe incorrect.',
        ),
      ),
    );
    expect(await auth.sessionEnCours(), isNull);
    auth.close();
  });
}

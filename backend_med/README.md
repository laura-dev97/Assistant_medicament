# Backend Assistant Médicaments

## Base de données persistante sur Render

Les données doivent être stockées dans une base partagée et persistante pour que
les fiches créées depuis un APK soient visibles sur les autres appareils. Sur
Render, créez une base PostgreSQL puis ajoutez à l'environnement du service web
la variable `DATABASE_URL` avec l'URL de connexion interne de cette base.
Redéployez ensuite le service. Le backend s'arrête explicitement sur Render si
cette variable manque, au lieu d'enregistrer silencieusement les fiches dans
un fichier SQLite éphémère.
Pour remplir la nouvelle base avec les deux fiches de démonstration, exécutez
une fois `python seed.py` depuis `backend_med` après avoir défini `DATABASE_URL`.

Les URL Render commençant par `postgres://` et `postgresql://` sont converties
automatiquement pour utiliser le pilote PostgreSQL. En local, le backend
continue d'utiliser `backend_med/medecine.db` si `DATABASE_URL` n'est pas
définie.

Après la configuration, vérifiez `GET /medicaments/`, puis ajoutez une fiche
depuis l'application et vérifiez qu'elle apparaît sur un autre appareil. La
base PostgreSQL doit être la même pour l'API consommée par tous les APK.

## Comptes mobiles

Les routes `POST /auth/register` et `POST /auth/login` enregistrent les comptes
dans la même base de données persistante. Les mots de passe sont stockés sous
forme de hachages PBKDF2 salés. Déployez le backend mis à jour avant de créer
des comptes depuis l'application. Les anciens comptes enregistrés uniquement
sur un appareil ne sont pas transférables : leurs utilisateurs doivent créer
un nouveau compte après le déploiement.

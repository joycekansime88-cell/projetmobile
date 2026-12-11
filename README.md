# Pizzeria POS — gestion multi-restaurants

Application Flutter **Offline First** de prise de commande et de gestion de restaurants. Toutes les données fonctionnelles sont conservées dans SQLite localement : l’application reste utilisable sans connexion Internet.

## Fonctionnalités livrées

### Client

- Inscription et connexion avec le rôle `client`.
- Sélection d’un restaurant parmi les restaurants enregistrés.
- Consultation du menu disponible, des catégories, tailles et prix.
- Ajout d’articles au panier et passage d’une commande.
- Consultation du statut de commande via l’historique filtré sur son compte.

### Restaurant

- Inscription d’un restaurant avec nom, adresse, téléphone et compte gestionnaire.
- Connexion sécurisée hors ligne : les mots de passe sont stockés sous forme de hash SHA-256.
- Espace de gestion indépendant pour chaque restaurant.
- Gestion du catalogue existant : catégories, produits, tailles et prix.
- Gestion des catégories, des produits, des tailles/prix et des suppléments associés.
- Réception, acceptation/refus et évolution des commandes : `en_attente`, `confirmee`, `en_preparation`, `prete`, `en_livraison`, `livree`, `annulee`.
- Gestion des livreurs : création d’un compte livreur, consultation des livreurs actifs et affectation d’une commande.
- Dashboard, cuisine, stock, paiements, rapports et factures conservés depuis le TP initial.

### Livreur

- Connexion avec son compte personnel.
- Liste des commandes qui lui sont affectées.
- Passage des statuts `prête` → `en livraison` → `livrée`.

## Compte de démonstration

Au premier lancement, la base crée automatiquement :

- Restaurant : **Pizza House Kinshasa**
- E-mail : `admin@pizzahouse.cd`
- Mot de passe : `demo123`

Le bouton « Créer un compte » permet de tester l’inscription d’un nouveau restaurant ou d’un client. Un livreur peut être créé depuis l’espace restaurant, menu **Livreurs**.

## Schéma SQLite et isolation des données

La base est versionnée (`dbVersion = 3`) et les migrations `onUpgrade` couvrent les bases du TP initial (v1→v2) et l’ajout de l’isolation des clients/paramètres par restaurant (v2→v3).

Tables ajoutées ou adaptées :

- `restaurants` : identité et coordonnées de chaque restaurant ;
- `users` : compte, rôle (`client`, `restaurant`, `livreur`) et rattachement au restaurant ;
- `categories`, `products`, `ingredients`, `customers`, `settings` : données isolées par `restaurant_id` ;
- `orders` : ajout de `restaurant_id`, `customer_user_id` et `courier_id` ;
- `delivery_assignments` : historique des affectations ;
- `extras` et `product_extras` : suppléments propres au restaurant et association aux produits.

`TenantContext` contient l’utilisateur connecté et le restaurant courant. Les repositories produits et commandes appliquent ce contexte lors des lectures et écritures, afin qu’un restaurant ne consulte pas les données d’un autre restaurant.

## Architecture

```text
lib/
  app/                         # MaterialApp, thème et routes
  core/
    constants/                 # statuts et constantes fonctionnelles
    database/                  # SQLite, migration v2 et données de démo
    utils/                     # dates, montants et helpers
  features/
    auth/                      # inscription, connexion, session locale
    client/                    # choix du restaurant, menu et panier client
    courier/                   # écran personnel du livreur
    couriers/                  # création et affectation des livreurs
    products/                  # catalogue, tailles et prix
    orders/                    # panier, commandes et cuisine
    dashboard/ inventory/ ...  # fonctionnalités du TP initial
```

La séparation demandée est conservée :

1. **Interface** : pages Flutter dans `presentation/` ;
2. **Logique métier** : modèles, `AppState`, statuts et règles du panier ;
3. **Accès aux données** : repositories et `DatabaseHelper` SQLite.

## Installation et lancement

Prérequis : Flutter 3.x et Dart 3.13 ou version compatible avec `pubspec.yaml`.

```bash
flutter pub get
flutter run -d chrome       # navigateur
flutter run -d windows      # Windows
flutter run                 # Android ou autre appareil disponible
```

Tests :

```bash
flutter test
```

## Consignes de validation du TP

1. Créer un restaurant A et un restaurant B avec deux comptes différents.
2. Ajouter un produit au restaurant A, puis vérifier qu’il n’apparaît pas dans le catalogue du restaurant B.
3. Créer un client, choisir A, passer une commande et vérifier qu’elle apparaît dans le dashboard de A.
4. Depuis A, créer un livreur et affecter la commande.
5. Se connecter avec le livreur, faire passer la commande à « En livraison », puis « Terminée ».
6. Vérifier que le client conserve la visibilité de son parcours de commande.
7. Couper la connexion Internet : les inscriptions, menus, commandes et changements de statut restent disponibles grâce à SQLite local.

## Choix techniques et limites connues

- Les montants sont stockés en entiers (FC) pour éviter les erreurs d’arrondi.
- Le fonctionnement hors connexion concerne les données locales ; une synchronisation serveur pourra être ajoutée ultérieurement.
- Les migrations sont exécutées au démarrage par SQLite. Pour repartir de zéro pendant les tests, supprimer la base applicative puis relancer l’application.

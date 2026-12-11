# Extension du TP : plateforme multi-restaurants

## Objectif

Transformer l’application initialement dédiée à une seule pizzeria en une plateforme locale capable de gérer plusieurs restaurants, trois rôles et les livraisons, tout en conservant les contraintes du TP initial : fonctionnement hors connexion, responsive design et séparation interface / métier / données.

## Règles de gestion

- Un restaurant possède ses propres catégories, produits, tailles, prix et suppléments.
- Les noms de catégories peuvent être identiques dans deux restaurants différents.
- Un produit et une commande sont toujours rattachés à un restaurant.
- Un client peut choisir le restaurant avant de composer son panier.
- Une commande est visible par son restaurant destinataire et par le client qui l’a créée.
- Seul le restaurant destinataire peut accepter, refuser, préparer et affecter une commande.
- Un livreur ne voit que les commandes affectées à son compte.
- Les statuts autorisés sont : `en_attente`, `confirmee`, `en_preparation`, `prete`, `en_livraison`, `livree`, `annulee`.

## Parcours de démonstration

1. Ouvrir l’application et utiliser le compte restaurant de démonstration.
2. Ouvrir **Livreurs**, créer un livreur et noter son e-mail/mot de passe.
3. Créer un compte client depuis l’écran de connexion.
4. Choisir un restaurant, ajouter une pizza au panier et envoyer la commande.
5. Revenir au compte restaurant, ouvrir **Commandes**, accepter la commande puis la faire passer par la cuisine.
6. Dans **Livreurs**, affecter la commande au livreur créé.
7. Se connecter comme livreur et cliquer sur **Partir**, puis **Livrée**.

## Critères d’acceptation

- Deux restaurants peuvent être inscrits sans mélange de données.
- Le catalogue d’un restaurant ne montre pas celui d’un autre.
- Les requêtes SQLite importantes utilisent `restaurant_id` ou `customer_user_id`.
- La migration de version 1 vers version 2 est déclarée dans `DatabaseHelper`.
- Les données restent consultables après coupure réseau.
- L’interface est utilisable sur petit écran et grand écran.
- `flutter test` passe après `flutter pub get`.

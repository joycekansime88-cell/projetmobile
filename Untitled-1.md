Je vais transformer ton idée en un **prompt professionnel, détaillé et structuré comme un cahier des charges technique**, que tu pourras directement soumettre à Cursor AI.

L'objectif est que Cursor se comporte comme un développeur Flutter Senior, qu'il construise une véritable application de gestion de pizzeria, et pas seulement une interface visuelle.

# **Prompt professionnel à soumettre à Cursor AI**

# PROJET : SYSTÈME COMPLET DE GESTION DE PIZZERIA – FLUTTER & SQLITE

## 1. RÔLE ET OBJECTIF

Agis comme un développeur Flutter Senior, architecte logiciel et expert en conception d'applications professionnelles de gestion commerciale.

Je souhaite développer une application complète de gestion de pizzeria avec Flutter et Dart.

L'application doit permettre de gérer efficacement les commandes, les pizzas, les clients, les paiements, les ventes et les stocks.

**IMPORTANT :** L'application doit fonctionner entièrement hors ligne (Offline First), sans nécessiter de connexion Internet pour ses fonctionnalités principales.

Utilise SQLite comme base de données locale pour assurer la persistance des données, même après la fermeture ou le redémarrage de l'application.

Ne crée pas uniquement une maquette. Développe un véritable système fonctionnel, avec une architecture propre, des fonctionnalités opérationnelles et une interface moderne.

## 2. TECHNOLOGIES À UTILISER

- Framework : Flutter.
- Langage : Dart.
- Base de données : SQLite.
- Package SQLite : sqflite.
- Gestion d'état : Provider ou Riverpod.
- Architecture : Clean Architecture avec séparation des responsabilités.
- Navigation : GoRouter.
- Gestion des images : image_picker.
- Stockage des préférences : shared_preferences.
- Génération de factures : pdf et printing.
- Gestion des dates : intl.
- Graphiques statistiques : fl_chart.

Choisis des versions compatibles et stables des packages.

## 3. DESIGN ET EXPÉRIENCE UTILISATEUR (UI/UX)

Créer une interface professionnelle, moderne, élégante et intuitive.

Le design doit être inspiré des logiciels modernes de point de vente (POS).

### Identité visuelle

- Couleur principale : rouge pizza.
- Couleur secondaire : orange.
- Fond : blanc ou gris très clair.
- Texte : noir ou gris foncé.
- Boutons avec coins arrondis.
- Cartes modernes avec ombres légères.
- Icônes intuitives.
- Animations fluides et discrètes.

### Affichage des images

L'application doit afficher des images illustratives des différentes pizzas.

Pour la démonstration :

- Utiliser des images locales ou des images de démonstration intégrées au projet.
- Prévoir une image de remplacement lorsqu'une image est indisponible.
- Afficher les images dans des cartes de produits.
- Permettre d'ajouter et de modifier les images des pizzas.
- Simuler un catalogue visuel réaliste avec plusieurs pizzas.

Ne dépends pas d'Internet pour afficher les images.

## 4. TABLEAU DE BORD (DASHBOARD)

Créer une page d'accueil avec les informations essentielles :

- Chiffre d'affaires du jour.
- Nombre total de commandes.
- Commandes en attente.
- Commandes terminées.
- Nombre de pizzas disponibles.
- Produits en rupture de stock.
- Dernières commandes.
- Graphique des ventes journalières et mensuelles.

Ajouter des raccourcis vers les principales fonctionnalités.

Les statistiques doivent être calculées à partir des données enregistrées dans SQLite.

## 5. GESTION DES PIZZAS ET PRODUITS

Créer un module complet de gestion des produits.

Fonctionnalités :

- Ajouter une pizza.
- Modifier une pizza.
- Supprimer une pizza.
- Afficher toutes les pizzas.
- Rechercher une pizza.
- Filtrer par catégorie.
- Définir le prix.
- Définir la description.
- Ajouter une image.
- Définir la disponibilité.
- Gérer les différentes tailles : petite, moyenne et grande.
- Définir les ingrédients.

Exemples de pizzas :

- Margherita.
- Reine.
- 4 Fromages.
- Pepperoni.
- Végétarienne.
- Poulet.
- BBQ Chicken.

Prévoir également des catégories : classiques, spéciales, végétariennes et boissons.

## 6. GESTION DES COMMANDES

C'est le module principal de l'application.

Créer une interface de prise de commande simple et rapide.

### Processus de commande

1. Sélectionner une ou plusieurs pizzas.
2. Choisir la taille.
3. Définir la quantité.
4. Ajouter des suppléments.
5. Ajouter des instructions particulières.
6. Sélectionner un client ou créer un nouveau client.
7. Calculer automatiquement le sous-total.
8. Calculer les éventuelles réductions.
9. Ajouter les frais de livraison si nécessaire.
10. Calculer le montant total.
11. Enregistrer la commande dans SQLite.

### Informations d'une commande

- Numéro unique de commande.
- Nom du client.
- Numéro de téléphone.
- Liste des produits commandés.
- Quantités.
- Prix unitaires.
- Sous-total.
- Réduction.
- Frais de livraison.
- Montant total.
- Mode de consommation : sur place, à emporter ou livraison.
- Date et heure.
- Statut de la commande.
- Notes particulières.

### Statuts des commandes

- En attente.
- Confirmée.
- En préparation.
- Prête.
- En livraison.
- Terminée.
- Annulée.

Permettre de modifier le statut facilement depuis l'interface.

Créer une page de suivi des commandes avec des filtres par statut et par date.

## 7. GESTION DES CLIENTS

Créer un module permettant de :

- Ajouter un client.
- Modifier ses informations.
- Supprimer un client.
- Consulter son historique de commandes.
- Rechercher un client.
- Enregistrer son nom et son numéro de téléphone.
- Enregistrer son adresse de livraison.

Autoriser également les commandes sans création obligatoire d'un compte client.

## 8. GESTION DES PAIEMENTS

Créer un système de paiement permettant de gérer :

- Paiement en espèces.
- Paiement mobile money.
- Paiement par carte.
- Paiement partiel.
- Paiement complet.
- Paiement en attente.

Enregistrer chaque transaction dans SQLite.

Afficher :

- Montant payé.
- Montant restant.
- Mode de paiement.
- Date du paiement.
- Statut du paiement.

Ne pas intégrer de véritable passerelle bancaire. Les paiements doivent être enregistrés localement et simulés dans cette première version.

## 9. GESTION DES STOCKS

Créer un module de gestion des stocks.

Fonctionnalités :

- Ajouter des ingrédients.
- Modifier les ingrédients.
- Définir les quantités disponibles.
- Définir les unités de mesure.
- Définir les seuils d'alerte.
- Afficher les stocks faibles.
- Enregistrer les entrées et sorties.
- Consulter l'historique des mouvements.

Prévoir un système de recettes : lorsqu'une pizza est vendue, les quantités d'ingrédients correspondantes sont automatiquement déduites du stock.

Effectuer les opérations de commande et de déduction des stocks dans une transaction SQLite pour éviter les incohérences.

## 10. FACTURES ET REÇUS

Créer un système de génération de factures.

Chaque facture doit contenir :

- Nom de la pizzeria.
- Logo.
- Numéro de commande.
- Date et heure.
- Informations du client.
- Liste des produits.
- Quantités.
- Prix unitaires.
- Montant total.
- Montant payé.
- Solde restant.
- Mode de paiement.

Permettre :

- De consulter la facture.
- De générer un PDF.
- D'imprimer le reçu.
- De partager le PDF.

## 11. RAPPORTS ET STATISTIQUES

Créer une section de rapports avec :

- Ventes du jour.
- Ventes de la semaine.
- Ventes du mois.
- Ventes par période.
- Produits les plus vendus.
- Produits les moins vendus.
- Nombre de commandes.
- Chiffre d'affaires.
- Paiements reçus.
- Paiements en attente.
- Historique des transactions.

Utiliser des graphiques intuitifs et des tableaux.

## 12. BASE DE DONNÉES SQLITE

Concevoir une base de données relationnelle bien structurée.

Prévoir au minimum les tables suivantes :

- categories
- products
- product_sizes
- ingredients
- recipes
- customers
- orders
- order_items
- payments
- stock_movements
- settings

Exigences :

- Définir les clés primaires et étrangères.
- Utiliser les index nécessaires.
- Prévoir les relations entre les tables.
- Implémenter les migrations de la base de données.
- Gérer les erreurs SQL.
- Éviter les doublons.
- Utiliser les transactions pour les opérations critiques.
- Conserver les données après redémarrage de l'application.

Utiliser des nombres entiers pour représenter les montants monétaires en francs congolais (FC), afin d'éviter les erreurs de précision des nombres décimaux.

## 13. FONCTIONNEMENT HORS LIGNE

L'application doit fonctionner sans Internet.

Toutes les fonctionnalités principales doivent être disponibles hors ligne :

- Gestion des pizzas.
- Gestion des clients.
- Prise de commandes.
- Gestion des paiements.
- Gestion des stocks.
- Génération des factures.
- Consultation des statistiques.

Les images doivent être stockées localement et leurs chemins enregistrés dans SQLite.

Aucune fonctionnalité essentielle ne doit dépendre d'une API distante.

Préparer éventuellement une architecture permettant d'ajouter une synchronisation avec un serveur distant dans une future version, sans rendre cette synchronisation obligatoire maintenant.

## 14. PARAMÈTRES

Créer une page de configuration permettant de modifier :

- Nom de la pizzeria.
- Logo.
- Adresse.
- Numéro de téléphone.
- Devise.
- Frais de livraison.
- Paramètres des reçus.
- Préférences de l'application.

## 15. ARCHITECTURE DU PROJET

Organiser le code selon une architecture modulaire, propre et évolutive.

Exemple :

lib/\
main.dart\
app/\
app.dart\
routes.dart\
theme.dart

core/\
database/\
database_helper.dart\
migrations.dart\
constants/\
utils/\
widgets/

features/\
dashboard/\
products/\
categories/\
orders/\
customers/\
payments/\
inventory/\
reports/\
invoices/\
settings/

Chaque fonctionnalité doit contenir, selon les besoins :

- data/
- domain/
- presentation/

Séparer clairement les modèles, les repositories, les services, les providers et les écrans.

Éviter de mettre toute la logique dans les widgets.

## 16. TESTS ET QUALITÉ

Prévoir :

- Tests unitaires des calculs.
- Tests des opérations SQLite.
- Tests des commandes.
- Tests de paiement.
- Tests de déduction des stocks.
- Vérification de la persistance après redémarrage.
- Gestion des erreurs et des champs obligatoires.
- Validation des formulaires.

Le code doit être propre, commenté lorsque nécessaire et facilement maintenable.

## 17. MÉTHODE DE DÉVELOPPEMENT OBLIGATOIRE

Ne génère pas tout le projet dans un seul fichier.

Travaille progressivement, comme un développeur Senior.

Étape 1 : analyser le projet Flutter existant et vérifier son environnement.

Étape 2 : proposer l'architecture complète et l'arborescence des fichiers.

Étape 3 : configurer les dépendances.

Étape 4 : créer la base de données SQLite et ses migrations.

Étape 5 : développer les modèles et repositories.

Étape 6 : créer le thème et les composants réutilisables.

Étape 7 : développer chaque module fonctionnel.

Étape 8 : connecter toutes les interfaces à SQLite.

Étape 9 : intégrer les images de démonstration.

Étape 10 : réaliser les tests et corriger les erreurs.

Étape 11 : vérifier le fonctionnement hors ligne.

Étape 12 : lancer l'application et vérifier chaque écran.

### RÈGLES IMPORTANTES

- Ne crée pas de simples boutons décoratifs.
- Chaque bouton doit avoir une fonctionnalité réelle.
- Ne laisse pas de données fictives dans les modules définitifs.
- Les données de démonstration doivent être identifiées comme telles.
- Ne simule pas la persistance avec une simple liste en mémoire.
- Toutes les opérations doivent utiliser SQLite.
- Respecte les bonnes pratiques Flutter et Dart.
- Évite les fichiers trop volumineux.
- Réutilise les composants communs.
- Corrige immédiatement les erreurs de compilation.
- N'écrase pas les fichiers existants sans vérifier leur contenu.

À la fin de chaque grande étape :

1. Explique brièvement ce qui a été réalisé.
2. Indique les fichiers créés ou modifiés.
3. Exécute les vérifications nécessaires.
4. Corrige les éventuelles erreurs avant de poursuivre.

## 18. RÉSULTAT ATTENDU

Je veux obtenir une véritable application professionnelle de gestion de pizzeria, avec :

- Une interface moderne et intuitive.
- Un catalogue de pizzas avec images.
- Une gestion complète des commandes.
- Une base de données SQLite.
- Une gestion des clients et des paiements.
- Un suivi des stocks.
- Des factures PDF.
- Des rapports et statistiques.
- Un fonctionnement entièrement hors ligne.

L'application doit être suffisamment bien structurée pour pouvoir évoluer vers une solution commerciale utilisable dans une véritable pizzeria.

**Commence par analyser le projet Flutter existant. Ensuite, présente-moi l'architecture proposée et commence le développement étape par étape.**

## **Mes recommandations pour améliorer encore ton projet**

Voici trois éléments que je te conseille particulièrement :

[Restaurant POS Dashboard UI by Mohammad Ali on Dribbble](https://images.openai.com/static-rsc-4/4Zifq5GqPZGxpCH1iXsa85tOF-gOCLw6Ku2VaJZug8xPCIKDGpgY9-y5KvV-FKfaH6-kyWXAMzwkd_v06fy-x7yVLDiZgf1mmK-RCYWHJFYLer4WbJVmgLYOwSPozY5MnwLsXq62MVG7Gn02J6Gi5ubM6RSOrQpvDb6uxdK5QYA?purpose=inline)

**1. Interface POS (caisse)**

Une interface où le caissier voit les pizzas avec leurs photos, clique sur une pizza, choisit la quantité et ajoute directement la commande au panier.

[Next-gen Kitchen Display Systems | Grafterr India](https://images.openai.com/static-rsc-4/ENYm1zS11FqeFhQdq5SslipC3l8-sSUp4NLmCcSOXL1o7kG6aezKak2SJQlynahXgeYQu7kmNutM0OuiYNjqlKavSSbdLqgQUMjFcSXkrtu91nUA7wBLrB6ax7DT3iL0rzykd7XzVspWr5hHLZ2Y8umRnqUzYmrr_zIS__vxkCc?purpose=inline)

**2. Écran de cuisine**

Un écran séparé où le cuisinier voit les nouvelles commandes, celles en préparation et celles qui sont prêtes.

[GENERATIONS PIZZA, Acworth - Photos & Restaurant Reviews - Order Online Food Delivery - Tripadvisor](https://images.openai.com/static-rsc-4/clI7tV5lOFi_RDOd0ISe5EPb2OTfrJPO9mpUMSHdBP6-3Mv55iHIopZJbJDhDgaCtrfJqQ8brIF2Oq9mdoA64pVWZ9yfe0pVLpo0CSEHh2rVaeOpIglVqgTR2G_w2PXzcNDzgY9RNaNAgEhjBbhoF0Uze1NZcaPbECmLk2W6Qe0?purpose=inline)

**3. Impression des tickets**

Permettre d'imprimer les reçus sur une imprimante thermique Bluetooth ou USB, même sans Internet.

## **Une dernière recommandation importante**

Je te conseille de demander à Cursor de développer d'abord une version fonctionnelle avec ces quatre priorités :

1. Dashboard.
2. Catalogue des pizzas avec images.
3. Prise et suivi des commandes.
4. SQLite et fonctionnement hors ligne.

Ensuite, ajoute les paiements, les stocks, les factures et les statistiques.

**Pourquoi ?** Parce qu'un projet aussi grand peut facilement devenir désorganisé si Cursor génère tous les modules simultanément.

L'objectif est d'obtenir une vraie application POS professionnelle, pas simplement une belle maquette Flutter.
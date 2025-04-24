# Djaye - Parcours Personnalisés au Bénin

![Djaye Logo](assets/images/logodjaye.png)

## Présentation

Djaye est une application mobile intelligente développée pour aider les utilisateurs au Bénin à vivre leur meilleure journée possible, en fonction de leur budget, leurs envies et les offres locales disponibles. L'application propose des parcours personnalisés composés d'activités, de lieux ou d'événements, permettant aux utilisateurs de découvrir de nouvelles expériences adaptées à leurs préférences.

## Fonctionnalités principales

### Pour les utilisateurs (Djaye)

- **Saisie vocale et textuelle**: Exprimez vos envies via texte ou commande vocale
- **Détection de l'humeur**: L'application adapte ses recommandations à votre état d'esprit
- **Génération IA de parcours**: Création automatique d'itinéraires adaptés à votre budget et vos préférences
- **Parcours multi-étapes**: Combinaisons optimisées d'activités (ex: brunch + plage + concert)
- **Carte interactive**: Visualisation des lieux, parcours et itinéraires
- **Wallet intégré**: Système de paiement pour tickets et réservations
- **Profil personnalisé**: Gestion de vos informations et préférences
- **Partage social**: Invitez vos amis à vous rejoindre

### Avantages

- **Budget maîtrisé**: Tous les parcours respectent votre budget indiqué
- **Découverte locale**: Promotion des commerces et événements locaux
- **Gain de temps**: Planification simplifiée de vos sorties et activités
- **Expérience personnalisée**: Suggestions adaptées à vos goûts et préférences

## Technologies utilisées

- **Frontend**: Flutter pour une application cross-platform (iOS et Android)
- **Backend**: Firebase (Authentication, Firestore, Cloud Functions)
- **Cartographie**: MapBox pour la visualisation et les itinéraires
- **Paiement**: Integration de KKiaPay pour les transactions en FCFA
- **IA**: Traitement du langage naturel pour comprendre les requêtes utilisateur
- **Design**: Interface utilisateur avec Glass Morphism et Material Design

## Installation

### Prérequis

- Flutter (version 3.27.3 ou supérieure)
- Dart (version 3.6.1 ou supérieure)
- Un compte Firebase
- Les clés API pour MapBox et KKiaPay

### Configuration

1. Clonez ce dépôt
   ```bash
   git clone git@github.com:ebenezer-ngblogni/BossFinal.git
   cd djaye
   ```

2. Installez les dépendances
   ```bash
   flutter pub get
   ```

3. Configurez le fichier `.env` à la racine du projet
   ```
   # CLOUDINARY
   CLOUDINARY_CLOUD_NAME=xxx
   CLOUDINARY_UPLOAD_PRESET=xxx
   CLOUDINARY_API_KEY=xxx
   CLOUDINARY_API_SECRET=xxx

   # MAPBOX
   MAPBOX_ACCESS_TOKEN=xxx
   MAPBOX_DOWNLOADS_TOKEN=xxx

   # GPT
   OPENAI_API_KEY=xxx

   # KKIAPAY
   KKIAPAY_PUBLIC_KEY=xxx
   ```

4. Lancez l'application sur un émulateur ou un appareil
   ```bash
   flutter run
   ```

## Licence

Ce projet est sous licence [MIT](LICENSE).

## ✉️ Contact

Pour toute question ou suggestion concernant Djaye, n'hésitez pas à contacter l'équipe de développement à [contact@djaye.io](mailto:ebenezerngblogni@gmal.com).

---

*Djaye - Vivez chaque jour au maximum*
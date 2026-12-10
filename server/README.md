# Installer Shūkan Nihongo sur le NAS

Résultat : une adresse `https://shukan.tailc96175.ts.net` que toi et tes potes ouvrez sur iPhone, avec un compte chacun.

- Le NAS fait tourner 3 conteneurs (projet Docker « shukan ») :
  - `shukan-git` récupère l'app depuis GitHub, puis toutes les heures : les mises à jour arrivent toutes seules ;
  - `shukan-ts` publie l'adresse sur internet avec Tailscale Funnel, sans ouvrir de port sur la Livebox ;
  - `shukan-pb` (PocketBase) gère les comptes et la progression de chacun.
- Ton coffre Vaultwarden n'est pas touché et reste privé.

## 1. Vérifier Tailscale (2 min)

Sur https://login.tailscale.com/admin :

1. **DNS** › vérifie que **HTTPS Certificates** est activé. Il l'est déjà, puisque ton coffre l'utilise.
2. **Access controls** : vérifie que la règle Funnel est présente. Sur les comptes récents, elle y est par défaut :
   ```json
   "nodeAttrs": [{ "target": ["autogroup:member"], "attr": ["funnel"] }]
   ```
   Si elle manque, ajoute-la et enregistre.
3. **Settings › Keys › Generate auth key** : laisse les options par défaut, clique sur **Generate key**, puis copie la clé (`tskey-auth-…`).

## 2. Créer le dossier

Dans **File Station**, crée le dossier `docker/shukan`.

## 3. Créer le projet Docker

1. UGOS › **Docker › Projet › Créer**.
2. Nom : `shukan`. Chemin : `/docker/shukan`.
3. Colle le contenu de [`docker-compose.yml`](docker-compose.yml), puis remplace les 3 valeurs :
   - `TS_AUTHKEY` : la clé copiée à l'étape 1 ;
   - `PB_ADMIN_EMAIL` : ton e-mail ;
   - `PB_ADMIN_PASSWORD` : un mot de passe long. Génère-le avec Bitwarden et garde-le dans ton coffre.
4. **Déployer**.

Attends 1 à 2 minutes : le temps que le dépôt soit téléchargé et que Tailscale obtienne son certificat.

## 4. Vérifier que ça marche

- Ouvre `https://shukan.tailc96175.ts.net` : la page de connexion de Shūkan doit s'afficher.
  - Si la machine s'appelle `shukan-1` dans la console Tailscale, l'adresse est `https://shukan-1.tailc96175.ts.net`.
- Teste aussi en 4G, Wi-Fi coupé et Tailscale désactivé sur l'iPhone. Si ça marche, tes potes y ont accès.

## 5. Créer les comptes

1. Ouvre `https://shukan.tailc96175.ts.net/_/` et connecte-toi avec `PB_ADMIN_EMAIL` / `PB_ADMIN_PASSWORD`.
2. **Collections › users › New record**, pour toi et pour chaque pote :
   - `email` ;
   - `password` (8 caractères minimum, deux fois) ;
   - `name` : le prénom, affiché dans l'app ;
   - coche `verified`.
3. Envoie à chaque pote : le lien, son e-mail et son mot de passe. Il pourra changer son mot de passe dans l'app (en bas de l'accueil).

Ne modifie pas les collections elles-mêmes (champs, règles) : c'est géré par le fichier de migration du dépôt.

## 6. Installer l'app sur un iPhone

1. Ouvre le lien dans **Safari**.
2. Bouton **Partager** › **Sur l'écran d'accueil** › **Ajouter**.
3. Ouvre l'app depuis l'écran d'accueil, puis connecte-toi.
4. Au premier lancement, l'app propose un **test de niveau** (10 questions). Il choisit le premier cours : un pote qui lit déjà les kana commence plus loin.

Pour la voix japonaise : Réglages › Accessibilité › Contenu énoncé › Voix › Japonais.

## Au quotidien

- **Hors ligne** : l'app marche sans réseau ; la progression est envoyée au NAS au retour du réseau.
- **Plusieurs appareils** : même compte = même progression (iPhone, Mac, PC).
- **Nouveaux cours** : écrits chaque vendredi dans `courses.json` sur GitHub, l'app les récupère toute seule.
- **Mises à jour de l'app** : `shukan-git` les récupère toutes les heures, rien à faire.
- **Sauvegarde** : tout est dans `docker/shukan/pb_data`. Ajoute ce dossier à tes sauvegardes du NAS.

## Dépannage

- **La page ne s'ouvre pas depuis la 4G** : vérifie la règle Funnel (étape 1.2), puis redémarre `shukan-ts`.
- **Erreur 502** : `shukan-pb` ne tourne pas, ou attend encore le dépôt. Regarde son journal : s'il affiche « En attente du dépôt GitHub… », vérifie le journal de `shukan-git`. Sinon, redémarre tout le projet, comme pour Vaultwarden.
- **Mot de passe admin oublié** : change `PB_ADMIN_PASSWORD` dans le projet, puis redéploie. Il est réappliqué à chaque démarrage.

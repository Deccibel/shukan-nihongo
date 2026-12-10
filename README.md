# 週刊 Shūkan Nihongo

## Version principale : web app + comptes sur le NAS

L'app est servie par ton NAS, avec un compte et une progression par personne, un test de niveau à l'inscription, et elle marche hors ligne une fois ajoutée à l'écran d'accueil de l'iPhone.
**Installation : voir [`server/README.md`](server/README.md).**

- `server/pb_public/` : l'app (web app installable).
- `server/pb_migrations/` : la base (comptes, progression).
- `server/docker-compose.yml` : le projet Docker pour UGOS.
- `courses.json` : les cours ajoutés chaque semaine.

Le projet Xcode ci-dessous reste une alternative pour ton iPhone seul (sans comptes).

---

Appli iOS pour apprendre le japonais en partant de zéro : un cours d'environ 1 h chaque samedi, et des fiches de révision consultables sans limite entre deux cours.

- **Cours** : chapitres (théorie, QCM, écoute, paires, kana à assembler, écriture, lecture), reprise possible au chapitre suivant.
- **Fiches** : flashcards recto/verso, tableaux hiragana/katakana, kanji vus, erreurs.
- **Hors ligne** : tout est embarqué dans l'app. Internet ne sert qu'à récupérer les nouveaux cours (`courses.json`).
- **Rappels** : notification le samedi à 10h30, et le dimanche à 18h si le cours n'est pas fait.
- **Voix japonaise** native d'iOS.

## Installer sur ton iPhone (Mac + Xcode)

1. Sur le Mac, installe **Xcode** depuis l'App Store (gratuit, environ 10 Go).
2. Télécharge ce dépôt : bouton vert **Code › Download ZIP**, puis décompresse-le.
3. Double-clique sur **ShukanNihongo.xcodeproj** pour l'ouvrir dans Xcode.
4. Xcode › **Settings › Accounts** › **+** › Apple ID : connecte-toi avec ton identifiant Apple habituel.
5. Dans la colonne de gauche, clique sur le projet **ShukanNihongo**, onglet **Signing & Capabilities**, puis choisis ton compte dans **Team** (« Ton nom (Personal Team) »).
   - Si Xcode signale que l'identifiant est déjà pris, change `com.deccibel.shukannihongo` en ajoutant quelque chose à la fin (par ex. `.pacome`).
6. Branche ton iPhone au Mac avec un câble. Sur l'iPhone, accepte « Faire confiance à cet ordinateur ».
7. Sur l'iPhone : **Réglages › Confidentialité et sécurité › Mode développeur** › activer (l'iPhone redémarre). Si l'option n'apparaît pas, elle s'affichera après le premier essai de l'étape 8.
8. En haut de Xcode, choisis ton iPhone comme destination, puis clique sur ▶ (ou ⌘R).
9. Au premier lancement, l'iPhone affiche « Développeur non approuvé » : **Réglages › Général › VPN et gestion de l'appareil** › ton Apple ID › **Faire confiance**. Relance l'app.
10. Accepte les notifications quand l'app les demande.

### Avec un compte Apple gratuit : renouveler tous les 7 jours

Une app installée avec un compte gratuit cesse de s'ouvrir au bout de 7 jours. Pour la prolonger, rebranche l'iPhone au Mac et refais ▶ dans Xcode : ta progression est conservée.
**Ne supprime jamais l'app**, sinon la progression (stockée sur l'iPhone) est perdue.

Avec un compte développeur payant (99 $/an), l'installation dure un an.

## Nouveaux cours

Les cours 1 à 8 sont dans l'app. Les suivants sont ajoutés chaque semaine dans `courses.json` et téléchargés automatiquement à l'ouverture de l'app : pas besoin de la recompiler.

Format d'un cours : voir `courses.json` et la fonction `chapSteps` dans `ShukanNihongo/web/index.html`.

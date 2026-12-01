# Muscu – appli Android (APK)

Ce dépôt compile **l'APK Android de Muscu**. L'appli est une *Trusted Web Activity* (TWA) : une coquille Android qui ouvre ta PWA
<https://simon256px.github.io/muscu/>. Quand tu publies une nouvelle version de la PWA, l'appli la reçoit toute seule : **pas besoin de recompiler**.
On ne recompile l'APK que pour changer le nom, les icônes ou le package.

- Package : `io.github.simon256px.muscu`
- Compilation : GitHub Actions (Bubblewrap, JDK 17, SDK Android) – rien à installer sur le PC
- Le dépôt est **public** (minutes Actions gratuites). Il **ne contient aucun secret** : la clé de signature vit dans les *secrets GitHub* et sur ton PC.

## 1. Générer ta clé de signature (une seule fois, sur ton PC)

Dans PowerShell, depuis le dossier de ce dépôt :

```powershell
.\outils\generer-keystore.ps1
```

Le script te demande un mot de passe (que tu tapes toi‑même), crée `Documents\muscu-keystore\muscu.keystore`, puis propose d'envoyer
les 3 secrets à GitHub avec `gh` (déjà connecté sur ton PC).

> **Sauvegarde `muscu.keystore` et son mot de passe** (clé USB, gestionnaire de mots de passe). Si tu les perds, tu ne pourras plus
> mettre à jour l'appli : il faudra désinstaller puis réinstaller. Ne les mets jamais dans le dépôt.

Pourquoi pas un workflow GitHub pour générer la clé ? Dans un dépôt public, les artefacts sont téléchargeables par tout compte GitHub connecté :
une clé générée là‑bas serait exposée.

## 2. (Alternative) Ajouter les secrets à la main

GitHub › dépôt `muscu-android` › Settings › Secrets and variables › Actions › New repository secret :

| Nom | Contenu |
|---|---|
| `KEYSTORE_BASE64` | le keystore en base64 : `[Convert]::ToBase64String([IO.File]::ReadAllBytes("$env:USERPROFILE\Documents\muscu-keystore\muscu.keystore")) \| Set-Clipboard` puis coller |
| `KEY_ALIAS` | `muscu` |
| `KEYSTORE_PASSWORD` | ton mot de passe (la clé et le keystore partagent le même) |

## 3. Compiler l'APK

GitHub › onglet **Actions** › « Compiler l'APK Muscu » › **Run workflow**. Après ~5 minutes, télécharge l'artefact `muscu-apk` (un zip contenant
`app-release-signed.apk`). Le résumé du job affiche l'empreinte SHA‑256 du certificat (publique).

## 4. Installer sur le téléphone

1. Copie `app-release-signed.apk` sur le téléphone (câble, Drive, e‑mail…).
2. Ouvre‑le ; Android demande d'autoriser l'installation depuis cette source (Firefox ou Fichiers) : accepte.
3. **Chrome doit être installé et activé** sur le téléphone (la TWA l'utilise, même si ton navigateur par défaut est Firefox).

Le premier APK s'ouvre **avec une barre d'adresse** en haut (mode « Custom Tab ») : normal tant que la vérification du lien n'est pas faite (§ 6). Tout fonctionne.

## 5. Récupérer tes données (tu utilises Firefox)

Les données de Muscu sont dans le stockage du navigateur. L'appli Android s'appuie sur **Chrome**, donc elle démarre **vide** : le stockage de Firefox
n'est pas visible. Deux façons de migrer ; **fais d'abord l'étape A, même si tu choisis ensuite B**.

### Méthode A – export / import JSON (la plus simple)

1. Dans **Firefox**, ouvre <https://simon256px.github.io/muscu/>, onglet **Routines** › section **Sauvegarde** › **⬇ Exporter mes données**.
   Un fichier `muscu-sauvegarde-AAAA-MM-JJ.json` arrive dans *Téléchargements*.
2. Mets une copie du fichier à l'abri (PC, Drive).
3. Installe l'APK (§ 4) et ouvre **Muscu**.
4. **Routines › Sauvegarde › ⬆ Importer**, choisis le fichier JSON, confirme « Importer… Tes données actuelles seront remplacées ».
5. Vérifie : nombre de séances, routines, stats. L'ancien Firefox reste intact en secours.

L'export contient routines, historique et réglages de l'appli. Il **ne contient pas** : la clé GitHub (à ressaisir, voir B) et les préférences du coach (à reparamétrer).
Pense aussi à ré‑autoriser les **notifications** dans l'appli (bouton 🔔 du chrono de repos).

### Méthode B – synchro GitHub (dépôt privé `muscu-donnees`)

1. GitHub › Settings › Developer settings › **Fine‑grained personal access tokens** › Generate : dépôt **uniquement** `Simon256px/muscu-donnees`,
   permission **Contents : Read and write**, rien d'autre.
2. Dans **Firefox** (avec tes données) : **Routines › Sauvegarde GitHub (privée)**, colle la clé, **Enregistrer la clé**, puis **Sauvegarde manuelle** et vérifie « ✓ Sauvegardé sur GitHub ».
3. Dans l'**appli Android** : colle la même clé au même endroit, puis **⬇ Récupérer depuis GitHub**.
4. Garde la clé dans un gestionnaire de mots de passe ; ne la partage jamais.

### Ensuite

Firefox et l'appli ont chacun leur copie : ne saisis tes séances que dans **l'appli** (ou garde la synchro GitHub active des deux côtés, la fusion en cas de conflit est gérée).
Ne désinstalle rien et n'efface pas les données de Firefox avant d'avoir vérifié l'import.

## 6. Plein écran (sans barre d'adresse) – plus tard, optionnel

Android doit vérifier que le site autorise l'appli. Pour un site `*.github.io` sous `/muscu/`, le fichier doit être servi à la **racine du domaine** :
`https://simon256px.github.io/.well-known/assetlinks.json`. Étapes :

1. Créer un dépôt public **`Simon256px.github.io`** (activer GitHub Pages sur `main`).
2. Y ajouter un fichier vide `.nojekyll` et `.well-known/assetlinks.json` :
   ```json
   [{
     "relation": ["delegate_permission/common.handle_all_urls"],
     "target": {
       "namespace": "android_app",
       "package_name": "io.github.simon256px.muscu",
       "sha256_cert_fingerprints": ["EMPREINTE:SHA256:DU:RESUME:DU:JOB"]
     }
   }]
   ```
3. Attendre la publication, vérifier l'URL dans un navigateur, puis relancer l'appli (au besoin vider les données de Chrome pour l'appli ou réinstaller).

## Changer quelque chose

- Nom, couleurs, icônes, package : `twa-manifest.json`, puis incrémenter `appVersionCode` et relancer le workflow. L'APK doit être signé avec **la même clé** pour s'installer par‑dessus.
- Changer de `packageId` crée une autre appli (et un autre stockage).

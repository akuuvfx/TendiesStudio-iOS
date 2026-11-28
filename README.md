# Tendies Studio pour iPhone et iPad

Application iOS minimale en SwiftUI qui embarque l'éditeur HTML Tendies Studio dans une `WKWebView`. L'interface permet l'import depuis Fichiers ou la Photothèque et propose les exports via la feuille de partage iOS.

## Compiler et installer

1. Ouvrez l'onglet **Actions** du dépôt et autorisez les workflows si GitHub vous le demande. Le workflow **iOS Build** démarre à chaque push sur `main`/`master`; il peut aussi être lancé avec **Run workflow**.
2. Attendez que le workflow soit terminé avec succès. Ouvrez l'exécution correspondante, puis téléchargez l'artifact **TendiesStudio-unsigned-ipa**.
3. Décompressez l'artifact téléchargé si nécessaire. Dans AltStore/AltServer, choisissez l'installation d'un fichier IPA et sélectionnez `TendiesStudio-unsigned.ipa`. Avec Sideloadly, glissez cet IPA dans la fenêtre puis lancez l'installation.
4. Un IPA non signé doit être sideloadé et signé par l'outil et le compte Apple utilisés; ce n'est pas une app distribuée par l'App Store.

## Contenu

- `TendiesStudio/Resources/TendiesStudio.html` : source HTML embarquée.
- `project.yml` : définition XcodeGen; le `.xcodeproj` est généré pendant la CI.
- `.github/workflows/ios.yml` : build simulateur puis build appareil non signé, emballé en `.ipa` conservé 30 jours.

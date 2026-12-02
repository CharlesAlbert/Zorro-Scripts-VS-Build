# Zorro-Scripts-VS-Build

Compiler des **stratégies Zorro** en DLL avec **Visual Studio** — **Zorro (x86)** et **Zorro64 (x64)** — à partir d'un
dossier de scripts. Multi-projets, générique, avec les **commandes `brokerCommand` nommées** disponibles dans les
scripts.

## Arborescence

```
Zorro-Scripts-VS-Build/
├─ ScriptsSrc/        # tes scripts de stratégie (*.cpp)
│   ├─ Hello.cpp
│   └─ Exemple_BrokerCommand.cpp
├─ Includes/          # en-têtes dispo aux scripts
│   └─ CA_BrokerCommands.h   # constantes brokerCommand nommées (copie depuis CA-Zorro)
├─ VisualStudio/      # GÉNÉRÉ : Zorro-Scripts.sln, <script>.vcxproj, ZorroStrategies.props, bin/, tmp/
├─ Tools/
│   ├─ Generate-ZorroSolution.ps1   # génère la solution depuis ScriptsSrc/
│   └─ Close-ZorroIfRunning.ps1      # ferme Zorro AVEC confirmation (pré-build)
├─ README.md
└─ .gitignore
```

## Prérequis

- **Visual Studio** avec les outils **C++ x86 et x64**.
- Une **installation Zorro** avec `include\zorro.h` et `Source\VC++\ZorroDLL.cpp`.
- Variable d'env **`ZorroLocation`** (sinon `C:\Zorro`) : `setx ZorroLocation "C:\Zorro"`.

## Démarrage

```powershell
# 1) Déposer tes .cpp dans ScriptsSrc\, puis générer :
powershell -ExecutionPolicy Bypass -File Tools\Generate-ZorroSolution.ps1
# 2) Ouvrir VisualStudio\Zorro-Scripts.sln -> choisir Release|x64 -> Générer (le projet, ou toute la solution)
```
La DLL `<nom>64.dll` (x64) est produite puis **copiée** dans `%ZorroLocation%\Strategy\`.

## 1) Commandes `brokerCommand` nommées

`Includes\CA_BrokerCommands.h` donne les noms (`CA_Bourse_Comptes`, `CA_Bourse_OrdreABlanc`, …). Le générateur :
- ajoute `Includes\` au **chemin d'include** (donc `#include <CA_BrokerCommands.h>` résout) ;
- **insère automatiquement** `#include <CA_BrokerCommands.h>` dans **tout script appelant `brokerCommand`** qui ne
  l'a pas encore (une simple mention en commentaire ne compte pas). Désactiver : `-NoIncludePatch`.

> **Synchronisation** : `CA_BrokerCommands.h` est une copie de celui de **CA-Zorro**. Si les codes évoluent côté
> plugin, recopie-le ici (la source de vérité reste CA-Zorro).

## 2) Fermeture de Zorro avec confirmation (pré-build)

Après un run, Zorro **garde la DLL verrouillée**. Avant chaque build, un **pré-build** lance
`Tools\Close-ZorroIfRunning.ps1` :
- si **Zorro ne tourne pas** → rien ;
- si **Zorro tourne** → **popup Oui/Non** (défaut **Non**). *Oui* = fermer Zorro puis compiler ; *Non* = **annuler**
  la compilation (on ne coupe **jamais** Zorro sans accord). Le message signale si Zorro **semble occupé**
  (Trade/Test/Train/Run — heuristique best-effort sur le titre de fenêtre).
- Désactiver globalement : propriété `ZorroAutoClose=false`. Variante « n'interrompre que si occupé » : ajouter
  `-OnlyIfBusy` à l'appel dans `ZorroStrategies.props` (pré-build).

## Configurations

`Debug|Win32`, `Release|Win32`, `Debug|x64`, `Release|x64`. Suffixe **64** en x64 (obligatoire Zorro64). **Débogage**
d'une DLL Debug (attach-to-process) : nécessite **Zorro S** ; sinon, utiliser **Release**.

## Ajouter / retirer un script

Dépose/supprime le `.cpp` dans `ScriptsSrc\`, relance `Generate-ZorroSolution.ps1`. GUID déterministes (MD5 du nom) →
régénération idempotente.

## Recette (un seul endroit)

`VisualStudio\ZorroStrategies.props` : flags (`/EHsc /fp:strict /Zc:wchar_t /MT /O2`), ordre d'include (Zorro **en
dernier**), sortie `<nom>64.dll`, copie post-build, pré-build de fermeture. Modifie-la là, pas dans chaque `.vcxproj`.

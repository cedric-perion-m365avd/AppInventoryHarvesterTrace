# Journal des modifications

Le format s'inspire de Keep a Changelog et le projet suit le versionnage sémantique.

## [1.0.0] - 2026-11-19

### Ajouté
- Script Get-AppInventoryHarvesterTrace.ps1 qui repère en lecture seule les jalons du déclencheur App Inventory dans un journal Harvester.
- Détection du premier jalon absent et relevé des freins connus, soit la récupération, les événements en attente, le compteur quotidien et la minuterie conservée.
- Jalon de contexte sur la cadence normale de collecte.
- Export facultatif du tableau vers un fichier CSV encodé en UTF-8.
- Documentation README, licence MIT et fichier .gitignore.

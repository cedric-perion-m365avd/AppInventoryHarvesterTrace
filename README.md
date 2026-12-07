# AppInventoryHarvesterTrace

Outil PowerShell en lecture seule qui repère dans un journal Harvester les jalons du déclencheur App Inventory d'Intune pour situer où le flux de collecte s'est arrêté.

## À quoi sert cet outil et pourquoi maintenant

Une application vient d'être installée sur un poste. Plusieurs minutes plus tard, elle n'apparaît toujours pas dans App Inventory. Avant de conclure à un bris, il faut savoir quel chemin de collecte s'applique à ce poste.

Patch My PC a observé le 21 septembre 2026 un agent Device Inventory qui réagit à l'installation d'une application au lieu d'attendre le cycle normal de quatre heures. Sur la version testée, le planificateur vérifie les changements toutes les cinq minutes. Au moment du billet, Microsoft ne documentait pas ce comportement qui dépend d'un déploiement contrôlé. C'est une préversion qui n'est peut-être pas active sur tous les postes ni dans tous les locataires.

Cet outil applique le contrôle reproductible décrit par la source. Il cherche chaque jalon dans l'ordre et note le premier qui manque. Il relève aussi les freins volontaires qui allongent parfois le délai sans indiquer une panne. Il lit le fichier sans le modifier et n'interroge aucun service.

## Prérequis

- Windows PowerShell 5.1 ou PowerShell 7.
- Les cmdlets intégrées Select-String et Export-Csv du module Microsoft.PowerShell.Utility ainsi que Test-Path du module Microsoft.PowerShell.Management.
- Un droit de lecture sur le fichier journal.
- Aucune permission Intune ni Microsoft Graph. Aucun rôle de locataire n'est nécessaire.

## Installation

- Téléchargez le fichier Get-AppInventoryHarvesterTrace.ps1 depuis ce dépôt.
- Placez-le dans un dossier de votre choix.
- Ouvrez une session PowerShell dans ce dossier.

## Utilisation

Analyse de base sur une copie du journal :

```powershell
.\Get-AppInventoryHarvesterTrace.ps1 -LogPath 'D:\Diag\copie-journal-harvester.log'
```

Analyse avec export CSV :

```powershell
.\Get-AppInventoryHarvesterTrace.ps1 -LogPath 'D:\Diag\copie-journal-harvester.log' -CsvPath 'D:\Diag\jalons.csv'
```

Présentation en tableau lisible :

```powershell
.\Get-AppInventoryHarvesterTrace.ps1 -LogPath 'D:\Diag\copie-journal-harvester.log' | Format-Table Type, Jalon, Occurrences, DerniereLigne -AutoSize
```

Le chemin du journal Harvester n'est pas fourni par la source. Vous devez donc indiquer -LogPath vous-même. Si le fichier est verrouillé, travaillez sur une copie.

## Exemple de sortie

La sortie suivante est fictive. Elle montre la forme attendue et non le résultat d'une exécution réelle.

```text
Type     Jalon                 Occurrences DerniereLigne
----     -----                 ----------- -------------
Jalon    1 Détection                     2          1840
Jalon    2 Mise en file                  2          1841
Jalon    3 Validation                    2          1902
Jalon    4 Collecte déclenchée           1          1903
Jalon    5 Cache invalidé                1          1904
Jalon    6 Requêtes de delta             1          1907
Jalon    7 Téléversement                 1          1908
Frein    Récupération active             1          1960
Frein    Événements en attente           1          1961
Frein    Compteur quotidien              1          1905
Frein    Minuterie conservée             1          1906
Contexte Cadence normale                 1          1500
Synthèse Conclusion
```

Les nombres ci-dessus sont inventés pour l'exemple.

## Comment lire le résultat

- Si la validation réussit sans que la collecte démarre, cherchez le frein de récupération.
- Si la collecte s'exécute sans téléversement, l'état correspond peut-être déjà à ce que le service connaît.
- Une absence totale de détection ne prouve pas une panne : aucune application n'a peut-être changé pendant la période couverte ou le déploiement contrôlé ne touche pas encore ce poste.

## Limites connues

- Les motifs recherchés sont ceux publiés par Patch My PC pour la version de l'agent testée en septembre 2026. Une autre version peut formuler ses messages autrement.
- La recherche ignore la casse. Le motif Validated changes peut aussi correspondre à une ligne de déclenchement qui contient validated changes.
- Le script ne compare pas les horodatages. Un journal peut contenir plusieurs déclenchements. L'outil affiche la dernière occurrence de chaque jalon pour que vous vérifiiez la cohérence vous-même.
- Les valeurs citées par la source viennent d'une seule capture de laboratoire. Le compteur quotidien et les délais peuvent changer tant que Microsoft ne documente pas ce déclencheur.
- Ce script n'a pas été exécuté sur un poste. Validez-le sur un journal réel avant de l'intégrer à une procédure.

## Article et sources

- Article : https://trivium365.com/blog/intune-app-inventory-journal-harvester-declencheur-cinq-minutes/
- Source Patch My PC : https://patchmypc.com/blog/intune-app-inventory-from-four-hours-to-about-five-minutes/?utm_term=rss
- Webinaire associé : https://www.youtube.com/watch?v=7E1AfcQkH3Q

La source Patch My PC rapporte que la documentation publique de Microsoft décrivait alors la collecte App Inventory comme s'exécutant plusieurs fois par jour avec le cycle de synchronisation MMP-C. Aucune adresse de documentation Microsoft n'est fournie dans les données de l'article. Reportez-vous à la source pour les renvois d'origine.

## Licence

Ce projet est distribué sous licence MIT. Consultez le fichier LICENSE.


## Démonstration en vidéo

https://www.youtube.com/watch?v=KHvFlkgsHSg

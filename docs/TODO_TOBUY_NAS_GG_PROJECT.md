# ToBuy - NAS GG-Project (Checklist)

Date: 2026-03-04
Contexte: hebergement GG-Project a la maison (Docker, API, front, Mongo, Redis, photo-ai).

## 1. Indispensable (acheter en premier)

- [ ] Boitier ATX avec 8 baies 3.5" minimum (bon airflow frontal).
- [ ] CPU Intel i3-12100 ou i5-12400 (iGPU utile).
- [ ] Carte mere ATX avec 6+ SATA (ideal 8 SATA).
- [ ] RAM DDR4 32 Go (minimum 16 Go).
- [ ] SSD NVMe 500 Go pour OS + Docker.
- [ ] Disques CMR NAS: commencer avec 4 x 8 To minimum.
- [ ] Alimentation 650-750W 80+ Gold.
- [ ] 3 ventilateurs silencieux 120/140 mm.
- [ ] Cables SATA et visserie HDD.

## 2. Recommande (stabilite / evolutivite)

- [ ] UPS/Onduleur 1000-1500 VA (arret propre).
- [ ] Carte reseau 2.5 GbE (si switch/NIC compatibles).
- [ ] Carte HBA LSI 9211-8i (si SATA carte mere insuffisant).
- [ ] 1 disque de spare (meme capacite que les HDD principaux).
- [ ] Pate thermique + nettoyage/cable management.

## 3. Optionnel (plus tard)

- [ ] Monter a 6 x 8 To ou 8 x 8 To selon croissance.
- [ ] Passer en ZFS RAIDZ2 si tu veux snapshots/compression natifs.
- [ ] Upgrade RAM a 64 Go si VMs/IA plus lourdes.
- [ ] Deuxieme NVMe (cache/backup local rapide).

## 4. Capacite cible (simple)

- [ ] Objectif court terme GG-Project: 20-30 To utiles.
- [ ] Objectif moyen terme: 30 To+ utiles.
- [ ] Si tu veux 30 To+ confortable en RAID6: viser 8 x 8 To ou 6 x 10 To.

## 5. Validation avant commande finale

- [ ] Verifier compatibilite boitier <-> nombre de HDD.
- [ ] Verifier nombre exact de ports SATA disponibles.
- [ ] Verifier nombre de connecteurs SATA de l'alimentation.
- [ ] Verifier budget global (materiel + disques + UPS).
- [ ] Verifier niveau sonore et conso electrique cible.


## 6. Actualisation du 30 novembre 2026 (proposition, aucun achat)

Nextcloud pour le Drive, GG-Project et ses services Docker sur le même serveur.
Objectif initial proposé : 4 x 12 To CMR en ZFS RAIDZ2, 48 To bruts,
24 To théoriques utiles (21,8 Tio avant overhead et réserves).
Conserver la checklist historique ci-dessus ; les choix suivants la remplacent
pour le devis, sous réserve de validation.

| Composant | Proposition | Budget TTC EUR |
|---|---|---:|
| Boîtier | Fractal Define 7 et supports pour 8 HDD | 200 (estimation) |
| CPU | Intel Core i5-12400 avec iGPU | 188,99 |
| Carte mère | MSI PRO B760-P WIFI DDR4 | 149 |
| RAM | 32 Go DDR4 UDIMM | 220 (estimation) |
| SSD | NVMe 1 To | 150 (estimation) |
| Alimentation | ATX 650 W Gold | 100 (estimation) |
| HBA | LSI 9300-8i mode IT + câbles adaptés | 90 (estimation) |
| Onduleur | Eaton 5E Gen2 1200 USB | 163,62 |
| Accessoires | Ventilation, câbles | 50 (estimation) |
| HDD | 4 x Seagate IronWolf ST12000VN0008 à 537,90 | 2151,60 |
| Total hors HDD | | 1311,61 |
| Total | | 3463,21 |

Prix ponctuels, disponibilité et frais de livraison non garantis.
Sources : https://www.boulanger.com/ref/9000606553 ; https://www.comparateur-gamer.fr/hdd/12-to ; https://techpriceindex.com/fr-fr/hdd?capacity=12000.
Offre HDD repérée chez Carrefour, carte mère Istarcomputer, onduleur Carrefour.

- [ ] Confirmer budget et prix de toutes les références estimées.
- [ ] Vérifier supports HDD réellement fournis et ventilation.
- [ ] Vérifier PCIe électrique disponible pour HBA et futur GPU, partage des lignes et ports SATA/M.2.
- [ ] Vérifier câbles HBA SAS vers SATA, refroidissement HBA, connecteurs alimentation et puissance au démarrage des HDD.
- [ ] Valider version OpenZFS et stratégie d'extension RAIDZ.
- [ ] Prévoir sauvegarde indépendante des données, configuration et bases Nextcloud ; tester restauration.
- [ ] Vérifier arrêt propre via NUT/USB et autonomie de l'onduleur.
- [ ] Chiffrer disque de secours, sauvegarde et GPU séparément (non inclus).
- [ ] Acheter, assembler, tester SMART et charge, puis déployer.

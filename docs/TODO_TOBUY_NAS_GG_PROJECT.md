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

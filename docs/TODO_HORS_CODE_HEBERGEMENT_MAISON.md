# TODO Hors Code - Hebergement Maison

Date: 2026-02-28
Contexte: domaine OVH + serveur auto-heberge a la maison.

## 1. DNS OVH

- [ ] Dans OVH `Zone DNS`, verifier que `A @` pointe vers l'IP publique de la box.
- [ ] Verifier que `A www` pointe vers la meme IP publique.
- [ ] Ajouter/verifier `A api` vers la meme IP publique.
- [ ] Ajouter/verifier `A vault` vers la meme IP publique (password manager).
- [ ] Supprimer toute entree `A` `213.186.33.5` (parking OVH).
- [ ] Supprimer les entrees `AAAA` sur `@`, `www`, `api` si IPv6 non configure.
- [ ] Verifier qu'il n'existe pas de redirection OVH active qui ecrase le DNS.
- [ ] Attendre la fin des `Taches recentes` OVH (etat `Termine`).

## 2. Reseau Box (NAT/PAT)

- [ ] Reserver une IP LAN fixe pour le serveur (DHCP reservation).
- [ ] Rediriger le port TCP `80` externe vers `IP_LAN_SERVEUR:80`.
- [ ] Rediriger le port TCP `443` externe vers `IP_LAN_SERVEUR:443`.
- [ ] Verifier que l'IP WAN de la box correspond bien a l'IP publiee en DNS.
- [ ] Si IP WAN differente de l'IP DNS, verifier la presence d'un CGNAT chez le FAI.

## 3. Firewall et service local

- [ ] Autoriser `80/tcp` et `443/tcp` sur la machine serveur.
- [ ] Verifier qu'aucun autre service n'occupe `80` et `443`.
- [ ] Lancer la stack: `make pwa-prod`.
- [ ] Verifier l'etat: `docker ps` (`traefik`, `api`, `front`, `worker` up; `api` healthy).

## 4. Validation DNS publique

- [ ] Verifier depuis un resolv public:
  - `nslookup gg-project.fr 1.1.1.1`
  - `nslookup www.gg-project.fr 1.1.1.1`
  - `nslookup api.gg-project.fr 1.1.1.1`
- [ ] Les 3 doivent renvoyer la meme IP publique du serveur maison.

## 5. Validation fonctionnelle externe

- [ ] Tester depuis 4G (pas Wi-Fi maison): `https://www.gg-project.fr`.
- [ ] Tester `https://gg-project.fr`.
- [ ] Tester `https://api.gg-project.fr` (ou endpoint API de sante).
- [ ] Tester `https://vault.gg-project.fr` (Vaultwarden).
- [ ] Si 4G OK mais Wi-Fi KO: configurer un DNS local/LAN ou hosts local (probleme de hairpin NAT).

## 6. Maintenance

- [ ] Mettre en place un DDNS si l'IP publique change.
- [ ] Surveiller le renouvellement TLS (Traefik/ACME) et l'expiration des certificats.
- [ ] Documenter la procedure de reprise (panne box, changement IP, reboot serveur).

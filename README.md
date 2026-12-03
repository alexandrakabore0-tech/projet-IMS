# Déploiement d'un cœur IMS natif sur Kamailio 6.1 et PyHSS

Projet TP Réseaux Télécoms Multiservices — ESMT Dakar  
Étudiante : Kaboré Soutongnoma Alexandra Kali T.

## Architecture et adressage
- **OS** : Ubuntu 24.04 LTS (`noble`)
- **Adresse IP** : `192.168.135.132`
- **Domaine IMS** : `ims.mnc001.mcc001.3gppnetwork.org`

| Composant | Logiciel | Ports | Dossier dans ce dépôt |
| :--- | :--- | :--- | :--- |
| P-CSCF | Kamailio 6.1 | SIP `5060`, Diameter `3871` | `kamailio_pcscf/` |
| I-CSCF | Kamailio 6.1 | SIP `4060`, Diameter `3869` | `kamailio_icscf/` |
| S-CSCF | Kamailio 6.1 | SIP `6060`, Diameter `3870` | `kamailio_scscf/` |
| HSS | PyHSS + Redis | Diameter `3868`, API `8080` | `pyhss/` |
| DNS | bind9 + resolved | `53` (A + SRV `_sip._udp`) | `dns/` |
| Services | systemd | — | `systemd/` |
| Tests & Scripts | SIPp / TShark / curl | — | `tests/`, `scripts/` |

## Procédure pour reproduire le déploiement
1. **Dépendances et compilation Kamailio 6.1** : installer les paquets système (`universe` activé : `mariadb-server`, `bind9`, `redis-server`, `sip-tester`, `sngrep`, `tshark`, libs dev), cloner la branche `6.1` et compiler avec les 11 modules `ims_*`, `cdp`, `cdp_avp`, `db_mysql`, etc., puis créer l'utilisateur `kamailio` et `/var/run/kamailio_*`.
2. **DNS (`dns/`)** : copier `ims.mnc001.mcc001.3gppnetwork.org`, `named.conf.local` et `named.conf.options` dans `/etc/bind/`, `ims.conf` dans `/etc/systemd/resolved.conf.d/`, puis redémarrer `bind9` et `systemd-resolved`.
3. **MariaDB** : créer les bases `pcscf`, `scscf`, `icscf` (`standard-create.sql` en premier), déclarer le S-CSCF (`sip:scscf.ims.mnc001.mcc001.3gppnetwork.org:6060`) et créer les comptes SQL (`@localhost` et `@127.0.0.1`, mot de passe `heslo`).
4. **PyHSS (`pyhss/`)** : cloner `pyhss` dans `/opt/pyhss`, créer le venv Python, copier `pyhss/config.yaml` vers `/opt/pyhss/config.yaml`, puis démarrer `diameterService.py`, `hssService.py` et `apiService.py`.
5. **Kamailio & systemd (`kamailio_*`, `systemd/`)** : placer chaque dossier dans `/etc/kamailio_{pcscf,icscf,scscf}`, vérifier la syntaxe avec `kamailio -c`, installer `systemd/kamailio-ims@.service` dans `/etc/systemd/system/` et lancer `systemctl enable --now kamailio-ims@{icscf,scscf,pcscf}`.
6. **Abonnés & Validation (`scripts/`, `tests/`)** : exécuter `bash scripts/provision_alice_bob.sh` pour créer Alice (`10001`) et Bob (`10002`), puis tester avec `sipp -sf tests/reg401.xml 192.168.135.132:5060 -i 192.168.135.132 -p 5090 -m 1 -trace_msg` et `tshark -r tests/reg.pcap -d tcp.port==3868,diameter -Y "sip || diameter"`.

## Arborescence du dépôt
```
.
├── dns
│   ├── ims.conf
│   ├── ims.mnc001.mcc001.3gppnetwork.org
│   ├── named.conf.local
│   └── named.conf.options
├── kamailio_icscf
│   ├── icscf.cfg
│   ├── icscf.xml
│   └── kamailio.cfg
├── kamailio_pcscf
│   ├── kamailio.cfg
│   ├── pcscf.cfg
│   ├── pcscf.xml
│   └── route
│       ├── mo.cfg
│       ├── mt.cfg
│       ├── register.cfg
│       ├── rtp.cfg
│       ├── websocket.cfg
│       └── xmlrpc.cfg
├── kamailio_scscf
│   ├── dispatcher.list
│   ├── kamailio.cfg
│   ├── scscf.cfg
│   └── scscf.xml
├── pyhss
│   └── config.yaml
├── README.md
├── rtpengine
│   └── rtpengine.conf
├── scripts
│   └── provision_alice_bob.sh
├── systemd
│   └── kamailio-ims@.service
└── tests
    ├── reg401_40530_messages.log
    ├── reg401_40538_messages.log
    ├── reg401_bob_40741_messages.log
    ├── reg401_bob.xml
    ├── reg401.xml
    └── reg.pcap

11 directories, 31 files
```

## Difficultés rencontrées et solutions apportées

### 1. Version d'Ubuntu trop ancienne
- **Problème** : sur Ubuntu 14.04 (trusty), les paquets `libpcre2-dev`, `python3-venv` et `sngrep` étaient introuvables.
- **Cause** : ces paquets n'existent pas dans les dépôts de cette version, trop ancienne.
- **Solution** : déploiement complet sur Ubuntu 24.04 LTS (noble), avec activation du dépôt `universe`.

### 2. Chemin relatif lors de la vérification du P-CSCF
- **Problème** : la commande `grep` sur `pcscf.cfg`, lancée depuis `/root`, renvoyait « No such file or directory ».
- **Cause** : le fichier était désigné par un chemin relatif, introuvable depuis le dossier courant.
- **Solution** : utilisation du chemin absolu `/etc/kamailio_pcscf/pcscf.cfg`.

### 3. Adresse IP d'exemple au lieu de l'adresse réelle
- **Problème** : avec l'adresse fictive `192.168.10.50`, `curl` se bloquait et SIPp échouait avec l'erreur `errno = 99`.
- **Cause** : cette adresse n'était pas celle de la machine, donc impossible à utiliser comme adresse locale.
- **Solution** : utilisation systématique de l'adresse réelle du serveur (`192.168.135.132`) et ajout des options `-i <IP> -p 5090` à SIPp.

### 4. Incompatibilité du client SIP MicroSIP
- **Problème** : MicroSIP ne parvenait pas à s'enregistrer sur le cœur IMS.
- **Cause** : MicroSIP ne gère que l'authentification Digest MD5 simple, alors que PyHSS exige l'IMS-AKA (AKAv1-MD5).
- **Solution** : validation de la chaîne complète avec le scénario SIPp `tests/reg401.xml` (Alice et Bob), puis analyse des trames avec TShark.

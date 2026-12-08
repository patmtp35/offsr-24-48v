# ESPHome — routeur solaire off-grid `offsr` (batterie 12 V, 24 V ou 48 V)

Ce dossier est **prêt à compiler** : il contient le composant `offsr` de SeByDocKy déjà patché
(flag 24 V / 48 V) et un YAML complet autonome (sans Home Assistant ou avec :) ).

```
esphome/
├── offroutsr-12-24-48v-standalone-runtime.yaml   # YAML PAR DÉFAUT : tension 12/24/48 V choisie dans l'interface
├── offroutsr-24-48v-standalone.yaml              # ancienne version : 12, 24 ou 48 V fixé à la compilation
├── bioffroutsr-12-24-48v-standalone-runtime.yaml # version à DEUX sorties (bioffsr), tension 12/24/48 V à la volée
└── components/
    ├── offsr/                         # composant de Seby (commit 12fb7b5) + patch 24/48 V
    └── bioffsr/                       # composant de Seby (commit dcbbcb9, 07/12/2026) + patch 12/24/48 V
```

Le composant est identique, octet pour octet, à `SeByDocKy/myESPhome` au commit `12fb7b5` (25/10/2026)
auquel on applique `../patches/offsr-24-48v.patch`. Il inclut le sélecteur `coeff_multiplier` ajouté par Seby le jour même.

## Principe

L'ESP32 règle une charge résistive (radiateur, ballon) pour qu'elle absorbe **l'excédent solaire** et que le courant
de batterie reste proche d'une consigne :

```
SmartShunt (BLE) ─► ESP32 / offsr ─► DAC GP8403 (0-10 V) ─► régulateur à angle de phase LSA ─► charge 230 V
                          ▲                                                 │
                          └────────── PZEM-004T (puissance réelle) ◄────────┘
```

- Le SmartShunt Victron fournit tension et courant batterie (lecture Bluetooth, aucun fil).
- Le PZEM ne corrige pas la régulation : il sert à détecter une coupure du thermostat de la charge (`thermostat_cut`).

## Matériel testé

| Élément | Référence | Remarque |
|---|---|---|
| ESP32 | DevKit `esp32dev` | |
| DAC | DFRobot Gravity GP8403 / GP8413 | adresse I2C **0x5F** sur mon module (pas 0x58) ; SDA GPIO22, SCL GPIO21 |
| Régulateur | Loncont LSA-H3P40YB | commande 0-10 V, angle de phase |
| Mesure puissance | PZEM-004T V4.0 100 A + tore | UART : ESP TX GPIO19 → RX PZEM, ESP RX GPIO18 ← TX PZEM, 9600 bauds, 2 bits de stop |
| Batterie | Victron SmartShunt | lu en Bluetooth (`esphome-victron_ble`) |
| Écran | OLED 0,96" 128×64 I2C, marquage **JMD0.96C** (contrôleur SSD1306 probable) | adresse `0x3C`, même bus I2C que le GP8403 (SDA GPIO22, SCL GPIO21), alimenté en 3V3 |
| Dissipateur | aluminium **110 × 75 mm** | porte le LSA ; sort par une lucarne du couvercle |

Câblage du PZEM : le 220 V sur ses bornes L/N, la liaison TTL en plus, et **le 5 V du connecteur TTL doit être relié**
(sans lui : octets aléatoires puis timeouts). Il se place côté entrée du LSA, avant le découpage.

## Installation

1. Copie le YAML dans ta configuration ESPHome (le composant `offsr` patché est téléchargé depuis ce dépôt GitHub, il n'y a pas
   de dossier `components/` à copier ; pour travailler hors ligne, remplace la source par `type: local` + `path: components`) et compile
   `offroutsr-12-24-48v-standalone-runtime.yaml` (version par défaut ; l'ancienne `offroutsr-24-48v-standalone.yaml` reste disponible).
2. Remplis les `substitutions:` en tête du YAML (il n'y a ni `secrets.yaml` ni `!secret`) : `wifi_ssid`, `wifi_password`,
   `ap_password`, `adress_ip`, `gateway_ip`, `dns_ip`, `smartshunt_mac`, `smartshunt_bindkey` (MAC et clé de liaison à lire
   dans VictronConnect), ainsi que `battery_nominal` (choix initial ; ensuite c'est le sélecteur de l'interface qui décide), `sensor_prefix` et le nom.
3. Mets tes coordonnées dans `sun:` (utile seulement si tu t'en sers dans des automatisations).
4. Compile et flashe. Version ESPHome testée : 2026.11.2 (version par défaut) ; l'ancienne version a été testée en 2026.9.1 puis mise à jour de la même façon (source `victron_ble` et `log_level`), sans recompilation depuis. Garde `log_level: "INFO"` :
   en `VERBOSE`, le journal est saturé par l'écran et la compilation échoue sur `victron_ble`.

**Sécurité réseau :** ce YAML n'active ni chiffrement de l'API ni mot de passe OTA, pour un routeur sur un réseau privé
de confiance (et sans Home Assistant). Si l'ESP32 est sur un réseau partagé, ajoute `api: encryption:` et un mot de passe OTA.

## Écran OLED

Écran 0,96" 128×64 en I2C (marquage `JMD0.96C`), branché en parallèle du GP8403 : VCC sur 3V3, GND, SDA GPIO22, SCL GPIO21.
Réglages en tête du YAML : `oled_address` (`"0x3C"`), `oled_model` (`"SSD1306 128x64"`, ou `"SH1106 128x64"` si l'image est
décalée ou bruitée sur les bords) et `i2c_frequency` (`"400kHz"`) et `oled_rotation` (`"180°"` ; `"0°"` pour l'orientation normale). Le scan I2C du journal doit afficher `0x3C` et `0x5F`.

Quatre lignes, rafraîchies chaque seconde :

1. **état** : `DESACTIVE`, `MANUEL`, `SHUNT ABSENT`, `BATTERIE BASSE` (tension sous `starting`), `THERMOSTAT COUPE`,
   `ROUTAGE ACTIF` (puissance mesurée ≥ 5 W) ou `VEILLE` ;
2. **sortie** en % (valeur envoyée au LSA : elle vaut `output_min` au repos, sans que la charge chauffe) ;
3. **puissance** mesurée par le PZEM, en W ;
4. **tension et courant** de la batterie.

La police est téléchargée à la compilation (`gfonts://`) : il faut un accès internet sur la machine qui compile.

**Icône de la charge** (versions `runtime` : `offroutsr-12-24-48v-…` et `bioffroutsr-12-24-48v-…`) : à droite, sous la ligne d'état, une icône de la charge
(`charge: "radiateur"` ou `"ballon"` ; `charge_pmax` = puissance nominale en W). L'écran est **monochrome** : pas de dégradé bleu → rouge, le niveau de chauffe
se lit au remplissage, proportionnel à la puissance mesurée / `charge_pmax` : cinq ailettes qui se remplissent pour le radiateur, une cuve qui se remplit du bas vers
le haut pour le ballon. Version `bioffsr` : `charge1` / `charge1_pmax` (voie 1, PZEM 1, icône du haut) et `charge2` / `charge2_pmax` (voie 2, PZEM 2, icône du bas) ;
les lignes de texte y sont raccourcies (`1:60% 2:60%`) pour laisser la place aux icônes, et la puissance affichée est la somme des deux charges.

## Flag 24 V / 48 V (ancienne version, tension fixée à la compilation)

```yaml
substitutions:
  battery_nominal: "24"      # "12", "24" ou "48"
```

| `battery_nominal` | seuil `starting` | seuil `charged` | seuil `discharged` |
|---|---|---|---|
| `48` (défaut du composant) | 53,0 V | 55,8 V | 55,6 V |
| `24` | 27,0 V | 28,0 V | 27,6 V |
| `12` (valeurs **supposées**, à valider) | 13,2 V | 14,0 V | 13,8 V |

- Le flag ne règle que les valeurs **par défaut**. Si l'ESP a déjà sauvegardé ces seuils en flash (premier démarrage,
  ou réglage fait dans l'interface web), la valeur sauvegardée garde la priorité : après un changement de flag,
  ressaisis les trois seuils une fois dans l'interface web.
- Les curseurs couvrent 10 à 64 V (la version par défaut les resserre selon la tension choisie).
- Les valeurs 24 V ont fonctionné sur un pack gel (test du 10/11/2026) mais restent des points de départ prudents : `charged` doit être
  la tension d'absorption de ton chargeur moins environ 0,2 V, et `starting` doit se placer au-dessus de la tension
  d'une batterie pleine au repos (~25,8 V). Mesure ton pack avant de t'y fier.

## Version par défaut : tension 12 / 24 / 48 V choisie à la volée

Fichier : [`offroutsr-12-24-48v-standalone-runtime.yaml`](offroutsr-12-24-48v-standalone-runtime.yaml). L'ancienne version
(`offroutsr-24-48v-standalone.yaml`, tension fixée à la compilation par `battery_nominal`) est conservée telle quelle.

Cette version ajoute un sélecteur `<prefix>_battery_nominal` (12 V / 24 V / 48 V, mémorisé en flash) et utilise le composant
`api_resync` de SeByDocKy pour que les bornes des curseurs `starting` / `discharged` / `charged` suivent la tension choisie
(10–16 V, 20–32 V ou 40–64 V). Au changement de tension, les trois seuils reprennent les valeurs par défaut de la nouvelle
tension ; au redémarrage, tes réglages en flash sont conservés. Toutes les valeurs sont dans les `substitutions`
(`v12_*`, `v24_*`, `v48_*`).

- Testée le 07/12/2026 (ESPHome 2026.11.2) : bascule des trois modes, bornes ajustées, seuils conservés après redémarrage.
- Les seuils **12 V sont des valeurs supposées** (gel / plomb, absorption ~14,2 V) : à valider avec ta batterie.
- Chaque changement de tension déconnecte l'API quelques secondes (resync). Change-la routage désactivé.
- Cette version utilise `log_level: "INFO"` et le fork `Kendzione/esphome-victron_ble` (épinglé sur un commit) :
  la source `Fabian-Schmidt/esphome-victron_ble` ne compile plus avec ESPHome 2026.11 (`str_snprintf` supprimé).
  Avec `log_level: "VERBOSE"`, le fork échoue encore sur un `format_hex_pretty()` du fichier `victron_ble.cpp`.

## Version à deux sorties : `bioffsr`

`bioffroutsr-12-24-48v-standalone-runtime.yaml` : même base que la version par défaut, mais avec le composant `bioffsr` de Seby
(deux sorties réparties par `weight`). Même sélecteur 12 / 24 / 48 V à la volée. **Non compilé, non testé sur matériel.**

| Sortie | Canal GP8403 | Entité de commande manuelle |
|---|---|---|
| `output1` | 0 | `${sensor_prefix}_manual_power_1` |
| `output2` | 1 | `${sensor_prefix}_manual_power_2` |

- Entités en plus de la version simple : curseur `weight` (0 = sortie 1 seule, 0,5 = défaut, 1 = sortie 2 seule), capteurs
  `output1_value` et `output2_value`, interrupteurs `output_never_zero`, `output1_enable` et `output2_enable`. L'écran OLED affiche les deux niveaux (`S1` / `S2`).
- **Deux PZEM** sur la même liaison Modbus : PZEM 1 (adresse 1) pour la sortie 1, PZEM 2 (`pzem2_address`, 2 par défaut) pour la sortie 2.
  `bioffsr` ne lit qu'une puissance : le YAML lui donne la somme (`power_feedback_total`). Deux PZEM neufs ont tous deux l'adresse 1 : change celle du second avant de les relier ensemble.
- Sans charge sur le canal 1, mets `weight` à 0 : tu retrouves le comportement de la version à une sortie.
- Le composant `bioffsr` est téléchargé depuis ce dépôt (`components: [bioffsr]`, même source Git que `offsr`).

## Reporter une nouveauté dans un YAML déjà flashé (sans perdre ses réglages)

Les YAML du dépôt contiennent des `A_REMPLIR` : les copier tels quels écrase tes valeurs (Wi-Fi, bindkey, MAC du SmartShunt). Pour reprendre une nouveauté
(par exemple l'icône de la charge) dans ton YAML actuel : ajoute les nouvelles substitutions (`charge`, `charge_pmax`, ou `charge1`, `charge1_pmax`,
`charge2`, `charge2_pmax`) et remplace le bloc `display:` par celui du dépôt. Il reste valable tant que tes identifiants (`bv`, `bc_smoothed`, `out_val`,
`pzem_power`…) sont ceux du dépôt. Change une chose à la fois : compile et valide l'écran avant de toucher à la régulation.

## Logique de régulation (à connaître avant de régler)

- **Cible de courant** selon la tension : sous `discharged` → `charging_setpoint` ; entre `discharged` et `charged`
  → `absorbing_setpoint` ; au-dessus de `charged` → `floating_setpoint`. Sous `starting`, la sortie est à 0.
- **`pid_mode` OFF (conseillé)** : la sortie s'incrémente à chaque cycle (sortie précédente + P + I + D).
  En **ON**, la sortie vaut seulement P + I + D ; avec les coefficients internes (0,001 / 0,0001 / 0,001) elle reste
  collée à `output_min` : la puissance ne monte pas.
- **`floating_setpoint`** : en dessous de 0 A, le routeur accepte de tirer du courant sur la batterie. Un petit
  positif (0,2 A sur mon banc) évite de décharger la batterie en régime établi.
- **`output_min`** : fraction de sortie en dessous de laquelle la charge ne conduit pas (zone morte du LSA et de la
  charge) ; à mesurer. `output_max` plafonne la puissance.
- **`thermostat_cut`** : si la puissance mesurée tombe sous 2 W alors que la sortie était au-dessus de `output_restart`,
  le routeur considère que le thermostat de la charge a coupé, ramène la sortie à `output_restart` et reprend la
  régulation quand la charge revient.
- **Intégrale** : elle s'accumule sans limite et n'est remise à zéro qu'au redémarrage. Surveille les montées brutales
  après une longue période sans soleil.

Valeurs relevées sur mon banc (radiateur bain d'huile 850 W, pack gel 24 V) : `pid_mode` OFF, `kp` 0,2, `ki` 0,2,
`kd` 0,3, `output_max` 0,85, `output_restart` 0,40, `floating_setpoint` 0,2 A. À adapter, rien de tout cela n'est universel.

## `coeff_multiplier`

Sélecteur ajouté par Seby : 10 / 1 / 0,1 / 0,01 (défaut 1). Il multiplie ensemble `kp`, `ki` et `kd` pour adapter
la plage des gains à la vitesse de la boucle. Un multiplicateur de 10 rend la montée dix fois plus rapide : à essayer
par petits pas, surtout sur une batterie ou un onduleur fragiles (un pas de puissance trop brusque peut provoquer
des appels de courant).

## Commande manuelle de la puissance

`manual_override` ne force pas une marche : il gèle la régulation (offsr n'écrit plus la sortie). Pour piloter la
puissance à la main, le YAML déclare un `fan` (curseur `manual_power`, 0-100 %) branché sur la même sortie.

1. `manual_override` ON, `activation` ON.
2. Règle le curseur `manual_power`.
3. Retour en auto : curseur à 0, puis `manual_override` OFF.

En manuel, plus aucune protection batterie n'agit. N'utilise pas le curseur hors `manual_override` : deux écritures
sur la même sortie.

## Mettre à jour le composant

Si Seby publie une nouvelle version de `offsr`, depuis la racine du dépôt :

```bash
UPSTREAM_REF=main ./apply.sh      # clone Seby, applique le patch, résultat dans build/components/offsr
```

Si le patch ne s'applique plus, `offsr` a changé en amont : il faut rebaser le patch.

## Provenance et licence

Le composant `offsr` est l'œuvre de [SeByDocKy](https://github.com/SeByDocKy/myESPhome) (extrait du projet pvbrain2).
Sa copie ici est celle du commit `12fb7b5`, plus le patch de ce dépôt. Le dépôt amont est sous licence MIT
(Copyright (c) 2026 e-2-nomy) : le texte est conservé dans `components/offsr/LICENSE`. Le reste du dépôt (patch, YAML,
documentation, boîtier) est sous MIT, Copyright (c) 2026 PFU (voir `../LICENSE`).

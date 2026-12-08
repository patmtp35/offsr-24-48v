# offsr 12 / 24 / 48 V — routeur solaire off-grid (composant de SeByDocKy, patché)

Patch minimal du composant ESPHome `offsr` de [SeByDocKy/myESPhome](https://github.com/SeByDocKy/myESPhome)
pour l'utiliser avec une **batterie 12 V, 24 V ou 48 V**. Version par défaut : la tension se choisit **dans l'interface**
(sélecteur mémorisé en flash, bornes des curseurs ajustées à la volée grâce à `api_resync` de Seby). L'ancienne version,
tension fixée à la compilation (flag `battery_nominal`, 12, 24 ou 48 V), est conservée. Le même principe est décliné pour
`bioffsr`, la version à **deux sorties** de Seby (section plus bas).

| Dossier | Contenu |
|---|---|
| [`esphome/`](esphome/README.md) | **À utiliser tel quel** : composants `offsr` et `bioffsr` déjà patchés + YAML complets + mode d'emploi. YAML par défaut : `offroutsr-12-24-48v-standalone-runtime.yaml` (tension choisie à la volée) ; ancienne version : `offroutsr-24-48v-standalone.yaml` (24 ou 48 V fixé à la compilation) ; deux sorties : `bioffroutsr-12-24-48v-standalone-runtime.yaml` |
| `patches/offsr-24-48v.patch` | le patch `offsr` seul, appliqué sur le commit `12fb7b5` de Seby |
| `patches/bioffsr-12-24-48v.patch` | le patch `bioffsr` seul, appliqué sur le commit `dcbbcb9` de Seby |
| `apply.sh` | clone Seby, applique chaque patch sur son commit, produit `build/components/offsr` et `build/components/bioffsr` |
| [`boitier3d/`](boitier3d/README.md) | boîtier imprimé en 3D (OpenSCAD), version une sortie. Le boîtier de `bioffsr` (trois modules coulissants : LSA 1, module central avec les deux PZEM, LSA 2) est **en conception, non finalisé** : il n'est pas dans ce dépôt |

> Tout le mérite du composant revient à SeByDocKy. Voir la section *Licence* sur la provenance du code.

## Version par défaut : tension 12 / 24 / 48 V choisie dans l'interface

Le YAML [`esphome/offroutsr-12-24-48v-standalone-runtime.yaml`](esphome/offroutsr-12-24-48v-standalone-runtime.yaml) ajoute un
sélecteur `battery_nominal` (12 V / 24 V / 48 V). Au changement de tension, les bornes des curseurs `starting` / `discharged` /
`charged` s'ajustent (10–16 V, 20–32 V ou 40–64 V) et les trois seuils reprennent les valeurs par défaut de la nouvelle tension ;
au redémarrage, tes réglages en flash sont conservés. Détails, limites et valeurs : [`esphome/README.md`](esphome/README.md).

- Testée le 07/12/2026 (ESPHome 2026.11.2) : bascule des trois modes, bornes ajustées, seuils conservés après redémarrage.
- Les seuils **12 V sont des valeurs supposées** : à valider avec ta batterie.
- Chaque changement de tension déconnecte l'API quelques secondes : change-la routage désactivé.

## Version à deux sorties : `bioffsr` (12 / 24 / 48 V choisi dans l'interface)

Seby a réécrit `bioffsr` le 07/12/2026 (commit `dcbbcb9`) : même régulation que `offsr`, mais **deux sorties** (`output1`, `output2`)
réparties par un curseur `weight` (0 = sortie 1 seule, 0,5 = les deux au même niveau, 1 = sortie 2 seule). Le même principe que ci-dessus
lui est appliqué : le patch [`patches/bioffsr-12-24-48v.patch`](patches/bioffsr-12-24-48v.patch) ajoute `battery_nominal` (12 / 24 / 48 V,
défauts des seuils) et élargit les bornes des trois seuils de 50–60 V à 10–64 V ; le YAML
[`esphome/bioffroutsr-12-24-48v-standalone-runtime.yaml`](esphome/bioffroutsr-12-24-48v-standalone-runtime.yaml) reprend le sélecteur
12 / 24 / 48 V à la volée (`api_resync`), avec GP8403 canal 0 pour la sortie 1 et canal 1 pour la sortie 2.

- **Non testé sur matériel** et **non compilé** : le contrôle a été statique (YAML, identifiants, clés de chaque plateforme, patch rejoué sur
  le commit amont). À compiler et à essayer sur banc avant de lui confier une charge.
- Le patch est pris sur un autre commit que celui d'`offsr` : `bioffsr` a été entièrement réécrit (une classe par plateforme), le patch `offsr` ne s'y applique pas.
- Les seuils 12 V restent des valeurs **supposées** (comme pour `offsr`).
- **Deux PZEM (un par charge, comme dans le boîtier à trois modules)** : `bioffsr` n'accepte qu'un seul `power_id` et applique le redémarrage
  thermostat (`thermostat_cut`) à la demande commune des deux sorties. Le YAML lui donne donc la **somme** des deux PZEM (capteur `power_feedback_total`) :
  coupure détectée seulement si les deux charges consomment moins de 2 W ; si un PZEM ne répond plus, la somme passe à NAN et la détection est suspendue.
  **Deux PZEM neufs ont la même adresse Modbus (1)** : change celle du second (`pzem2_address`, 2 par défaut) avant de les mettre sur la même liaison.
- **Gain de boucle** : à chaque mesure de courant, la demande varie de `0,001 × coeff_multiplier × kp × erreur`, et le courant batterie réagit de
  `(puissance des sorties actives) / (tension batterie)` par unité de demande. À `weight` 0,5, les deux charges comptent ; à tension plus basse, le
  même gain `kp` donne une boucle plus nerveuse (12 V : 4 fois celle de 48 V pour les mêmes charges). Ordre de grandeur non mesuré : si la
  sortie oscille, baisse `kp` ou passe `coeff_multiplier` à 0,1.
- Le curseur `weight` et la sortie 2 sans charge branchée : sans rien sur le canal 1, mets `weight` à 0 pour retrouver le comportement d'`offsr`.

## Écran OLED : icône de la charge

Les deux YAML `runtime` (`offroutsr-12-24-48v-…` et `bioffroutsr-12-24-48v-…`) dessinent à droite, sous la ligne d'état, une icône de la charge :
`charge: "radiateur"` ou `"ballon"` et `charge_pmax` (puissance nominale en W) dans les `substitutions:`. Version `bioffsr` : `charge1` / `charge2`
et `charge1_pmax` / `charge2_pmax`, une icône par voie, l'une sous l'autre. L'écran est **monochrome** : pas de dégradé bleu → rouge ; le niveau de
chauffe se lit au remplissage (ailettes du radiateur, cuve du ballon), proportionnel à la puissance mesurée / `charge_pmax`. L'ancienne version à
tension fixe n'a pas cette icône. Détails et mise en page : [`esphome/README.md`](esphome/README.md). **Validée sur matériel le 08/12/2026 pour `offsr` (radiateur).** Les deux icônes de `bioffsr` n'ont pas été compilées (mise en page vérifiée sur un aperçu seulement).

## Pourquoi un patch

Dans le composant d'origine, les seuils de tension batterie sont **bornés en dur** pour un pack ~48 V
(pas modifiables par substitutions yaml) :

| Entité | Bornes d'origine | Défaut d'origine | Bornes patchées | Défaut patché (`battery_nominal: 24`) |
|---|---|---|---|---|
| `starting_battery_voltage` | 45–60 V | 53.0 V | 10–64 V | 27.0 V |
| `charged_battery_voltage` | 50–60 V | 55.8 V | 10–64 V | 28.0 V |
| `discharged_battery_voltage` | 45–60 V | 55.6 V | 10–64 V | 27.6 V |

Sur un 24 V, les curseurs ne peuvent donc pas descendre sous 45 V. Le patch élargit les bornes à 10–64 V
(les deux tensions tiennent sur le même curseur) et choisit les défauts avec le flag `battery_nominal` (voir plus bas).
Les bornes sont dans `components/offsr/number/__init__.py`, les défauts C++ dans `components/offsr/offsr.h`.
Dans la version par défaut (tension choisie à la volée), ces bornes de 10–64 V sont ensuite resserrées à l'exécution selon la tension choisie.

Les consignes en ampères (`charging/absorbing/floating_setpoint`) ne sont pas liées à la tension et ne sont pas modifiées.

### Flag 24 V / 48 V (`battery_nominal`) — version à tension fixe

Le patch ajoute une option au composant `offsr`, sans changer le comportement par défaut (48 V = valeurs d'origine de Seby) :

```yaml
substitutions:
  battery_nominal: "24"      # "12", "24" ou "48"

offsr:
  - id: my_offsr1
    # ...
    battery_nominal: ${battery_nominal}
```

| `battery_nominal` | `starting` | `charged` | `discharged` |
|---|---|---|---|
| `48` (défaut) | 53.0 V | 55.8 V | 55.6 V |
| `24` | 27.0 V | 28.0 V | 27.6 V |
| `12` (valeurs **supposées**, à valider) | 13.2 V | 14.0 V | 13.8 V |

**Piège :** ce flag ne fixe que les valeurs **par défaut**. Si les seuils ont déjà été sauvegardés en flash par le routeur
(première utilisation, ou réglage fait depuis l'interface web), cette valeur sauvegardée reste prioritaire. Après un
changement de flag, ressaisis une fois les trois seuils dans l'interface web (ou efface la flash).

### Multiplicateur de gains (`coeff_multiplier`)

Depuis le 25/10/2026, Seby ajoute dans `offsr` un sélecteur `coeff_multiplier` (10 / 1 / 0.1 / 0.01, défaut 1) qui multiplie
les trois gains `kp`, `ki` et `kd`. Il est inclus dans la version amont utilisée ici ; l'exemple yaml l'expose
(`select:`). Il sert à adapter les gains à la vitesse de la boucle sans retoucher le rapport entre `kp`, `ki` et `kd`.
Un multiplicateur de 10 accélère la montée **dix fois** : à n'essayer que par petits pas sur une batterie fragile.

### Choix des seuils pour un gel 24 V

- `starting` : 27.0 V. Une batterie pleine au repos est à ~25.8 V ; à 27.0 V le chargeur travaille réellement.
- `discharged` : 27.6 V (floating d'un gel 24 V, 13.8 V × 2).
- `charged` : tension d'absorption du chargeur − 0.2 V (28.0 V pour une absorption à 28.2 V).
- Un seuil `charged` trop bas fait voler au routeur le courant de fin de charge : l'absorption n'est jamais terminée, ce qui use vite un gel.
- Si ton chargeur compense en température, son absorption monte en hiver (~−48 mV/°C en 24 V) : revois `charged` à la hausse.

**Les défauts 24 V ont fonctionné sur un pack gel (test du 10/11/2026), mais restent des points de départ prudents.** Ils sont à régler
selon la chimie et l'état de ta batterie (le test a été fait avec un pack gel de plus de 10 ans) :
mesure la tension au repos de ton pack avant de t'y fier.

## Utilisation

```bash
git clone https://github.com/SeByDocKy/myESPhome.git
cd myESPhome
git checkout 12fb7b5   # version amont sur laquelle le patch a été testé (25/10/2026)
patch -p1 < /chemin/vers/patches/offsr-24-48v.patch
```

ou `./apply.sh` depuis ce dépôt (clone Seby figé sur le commit `12fb7b5`, patch, résultat dans `build/components/offsr`).
`UPSTREAM_REF=main ./apply.sh` essaie la dernière version de Seby ; si le patch ne s'applique plus, c'est que `offsr` a changé en amont.

Les YAML du dépôt téléchargent directement le composant patché depuis ce dépôt (une seule source de vérité, pas de copie
locale à maintenir) :

```yaml
external_components:
  - source:
      type: git
      url: https://github.com/patmtp35/offsr-24-48v
      ref: main            # ou l'identifiant d'un commit pour figer une version
      path: esphome/components
    components: [offsr]
    refresh: 1d            # "0s" pour re-télécharger à chaque compilation
  - source: "github://SeByDocKy/myESPhome@main"
    components: [gp8403]
    refresh: 0s
  - source: "github://SeByDocKy/myESPhome@main"   # version par défaut (tension choisie à la volée)
    components: [api_resync]
    refresh: 1d
```

Le yaml complet par défaut est `esphome/offroutsr-12-24-48v-standalone-runtime.yaml` ; l'ancienne version à tension fixe est
`esphome/offroutsr-24-48v-standalone.yaml` (tout se règle dans les `substitutions:` en tête, sans `secrets.yaml` : voir
[`esphome/README.md`](esphome/README.md)).
Version ESPHome testée : 2026.11.2 pour la version par défaut (l'ancienne version, tension fixe, utilise la même source `victron_ble` et le même `log_level: "INFO"` ; elle n'a pas été recompilée depuis ce changement).

## Schéma de câblage et photos

![Schéma de câblage](docs/schema-cablage.png)

Schéma vectoriel : [`docs/schema-cablage.svg`](docs/schema-cablage.svg). Bornes du LSA à vérifier sur la notice de ton exemplaire ;
le câblage 230 V se fait hors tension.

| Boîtier fermé | Boîtier ouvert | Face avec écran OLED |
|---|---|---|
| <img src="docs/photo-boitier-ferme.jpg" width="260" alt="Boîtier fermé, dissipateur du LSA et câbles d'entrée et de sortie"> | <img src="docs/photo-boitier-ouvert.jpg" width="420" alt="Intérieur : ESP32 sur platine à bornes, GP8403, PZEM nu, module 230 V vers USB et LSA sur son dissipateur"> | <img src="docs/photo-boitier-ecran-oled.jpg" width="320" alt="Boîtier monté : écran OLED sur son support, fenêtre USB, trou d'antenne"> |

*Fermé* : dissipateur du LSA en face avant, câbles d'entrée et de sortie. *Ouvert* : ESP32 sur platine à bornes, DAC GP8403,
PZEM nu, module 230 V → USB fixé sur la plaque de séparation, LSA-H3P40YB sur son dissipateur. *Écran OLED* : support imprimé fixé par 4 vis M2 sur la paroi, à côté de la fenêtre USB.

## Matériel testé

ESP32 DevKit (esp32dev) · DFRobot Gravity GP8403/GP8413 (DAC I2C 0-10 V) · Loncont LSA-H3P40YB
(SSR à commande analogique 0-10 V ; deux pour `bioffsr`) · PZEM-004T V4.0 (TTL ; deux pour `bioffsr`) · SmartShunt Victron lu **en Bluetooth**
(`esphome-victron_ble`, fork `Kendzione` épinglé pour ESPHome ≥ 2026.11) au lieu de l'UART.
Écran OLED 0,96" 128×64 I2C (marquage JMD0.96C, SSD1306 probable, adresse 0x3C) · dissipateur aluminium 110 × 75 mm
pour le LSA (détails dans [`esphome/README.md`](esphome/README.md)).

## Retours d'expérience (banc de test)

- **Adresse I2C du GP8403** : mon module Gravity apparaît à `0x5F`, pas à `0x58`. Lance un scan I2C
  (`i2c: scan: true`) ; sinon : `not acked` à chaque écriture et sortie à 0.
- **`output_min` / `output_max` / `output_restart`** sont de simples valeurs de départ (0.18 / 0.85 / 0.4 dans `offsr.h`),
  réglables 0–1 et mémorisées en flash. La zone morte de conduction dépend du LSA et de la charge : à mesurer.
- **PZEM** : deux liaisons distinctes —  le 220 V sur ses bornes L/N (il s'alimente et mesure la tension par là),
  et la liaison TTL. Sur la TTL : **TX ESP32 → RX PZEM, RX ESP32 → TX PZEM**, et **le 5 V du connecteur TTL doit être
  câblé** : sans lui, le Modbus renvoie des octets aléatoires (`0x80`, `0x00`…) puis des timeouts.
  Le PZEM se place côté **entrée** du LSA (avant le découpage), comme sur les schémas de Seby.
- `power_mini` (seuil de détection de coupure thermostat) est fixé à 2 W dans `offsr.cpp`.

## Limites / non testé

- **Validé en 24 V (10/11/2026)** : routeur en service tout un après-midi sur un pack gel 24 V à peu de soleil ; une fois la
  batterie pleine, le surplus est bien envoyé au radiateur. Validé aussi en 48 V sur banc (radiateur bain d'huile alimenté
  par l'onduleur : le courant de batterie converge vers la cible sans oscillation).
- **Pas encore testé** : fort ensoleillement (sortie à `output_max` avec la batterie qui charge encore), passages nuageux
  prolongés, et la charge finale (ballon 1200 W). PID (kp/ki/kd) réglé sur ampoule / radiateur bain d'huile, avec
  `ki = 0` et `kd = 0`.
- Détection `thermostat_cut` non testée avec un vrai ballon à thermostat.
- Version par défaut (tension à la volée) : bascule testée le 07/12/2026 ; régulation à tester sur batterie 48 V réelle le 08/12/2026.
- Version `bioffsr` (deux sorties) : ni compilée ni essayée sur matériel ; seul le contrôle statique a été fait. Elle suppose deux PZEM (adresses Modbus différentes) et la voie 2 câblée sur le canal 1 du GP8403.
- Icône de la charge : validée sur `offsr` (radiateur, 08/12/2026) ; ballon et version `bioffsr` (deux icônes) non essayés.


## Licence

MIT, sur l'ensemble du dépôt :

- le patch, le YAML, la documentation et le boîtier 3D : MIT, Copyright (c) 2026 PFU (fichier `LICENSE`) ;
- les composants `esphome/components/offsr/` (code de SeByDocKy, copie du commit `12fb7b5` + patch) et `esphome/components/bioffsr/` (copie du commit `dcbbcb9` + patch) : MIT, Copyright (c) 2026 e-2-nomy
  (fichiers `esphome/components/offsr/LICENSE` et `esphome/components/bioffsr/LICENSE`, repris du dépôt amont [myESPhome](https://github.com/SeByDocKy/myESPhome),
  qui a ajouté sa licence MIT le 28/10/2026).

## Commande manuelle de la puissance

`manual_override` ne force pas une marche : il gèle la régulation (offsr n'écrit plus la sortie). Pour piloter la puissance à la main, l'exemple déclare un `fan` (platform `speed`) branché sur la même sortie, comme le suggère le code d'origine de SeByDocKy (bloc `fan:` commenté).

1. `manual_override` ON, `activation` ON.
2. Régler le curseur `manual_power` (0-100 %).
3. Retour en auto : curseur à 0 / OFF, puis `manual_override` OFF.

Attention : en manuel, plus aucune protection batterie n'agit, et le curseur ne doit pas être utilisé hors `manual_override` (deux écritures sur la même sortie).

the development could be assisted by an AI agents, closely coached and supervised by developers. Particular attention is given to the software architecture, code quality, maintainability, and test coverage, with the goal of ensuring a robust and well-engineered codebase.

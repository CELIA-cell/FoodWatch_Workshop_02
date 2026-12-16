# PostgreSQL et transactions (livrables 05 et 07)

## 0. Reconstruire la base (mode d'emploi)

La base elle-même n'est pas dans le repo : on la recrée avec les scripts.

**Prérequis**
- PostgreSQL 18 (version utilisée) avec `psql` accessible dans le terminal.
- Cloner le repo et se placer à la racine du projet (les chemins des CSV sont relatifs).
- Avant de lancer les scripts (accents) : `$env:PGCLIENTENCODING = "UTF8"`
- Ne jamais écrire le mot de passe dans un fichier du repo.

**Étapes (PowerShell, depuis la racine du projet)**
```powershell
psql -U postgres -c "CREATE DATABASE foodwatch;"
psql -U postgres -d foodwatch -f database/staging/01_create_staging.sql
psql -U postgres -d foodwatch -f database/staging/02_load_staging.sql
psql -U postgres -d foodwatch -f database/staging/03_create_trusted.sql
psql -U postgres -d foodwatch -f database/procedures/01_functions.sql
psql -U postgres -d foodwatch -f database/procedures/02_procedures.sql
psql -U postgres -d foodwatch -f database/procedures/03_transaction_tools.sql
psql -U postgres -d foodwatch -c "CALL trusted.sp_load_all();"
```
Si la base `foodwatch` existe déjà (Workshop #01), sauter le `CREATE DATABASE`.
Le schéma `public` (Workshop #01) n'est pas nécessaire au pipeline : il sert seulement de référence.

**Vérification**
```sql
SELECT * FROM trusted.fn_batch_report((SELECT max(batch_id) FROM staging.load_batch WHERE status = 'SUCCESS'));
```
Attendu : countries 3/3, commodities 18/18, markets 5/5, price_observations 2393 acceptées / 2093 chargées / 300 erreurs.

**Relancer après une correction des sorties KNIME**
1. Remplacer les CSV dans `knime/outputs/`.
2. Relancer `02_load_staging.sql` (il vide staging puis recharge).
3. Vider trusted, puis recharger :
```sql
TRUNCATE trusted.price_observations, trusted.markets, trusted.commodities,
         trusted.countries, trusted.load_error_log RESTART IDENTITY;
CALL trusted.sp_load_all();
```

**Rejouer les démonstrations de transactions**
```powershell
$env:PGCLIENTENCODING = "UTF8"
cmd /c "psql -U postgres -d foodwatch -a -f database\tests\transactions_demo.sql > evidence\transactions_log.txt 2>&1"
```
Les lignes `ERREUR:` du log sont des échecs voulus. Chaque exécution ajoute une ligne `FAILED` dans `staging.load_batch` (sans effet sur le chargement).

**Problèmes fréquents**
| Symptôme | Cause et solution |
|---|---|
| `\copy` ne marche pas | commande réservée à `psql`, pas à pgAdmin |
| `chargÃ©es` ou accents abîmés | `PGCLIENTENCODING` non défini à UTF8 avant de lancer les scripts |
| `relation ... does not exist` | scripts lancés dans le mauvais ordre |
| 2 119 erreurs `23505` | `sp_load_all` appelé deux fois sans vider trusted |
| fichier CSV introuvable | `psql` lancé hors de la racine du projet |

## 1. Architecture de la base
Base `foodwatch`, trois schémas :
- `public` : Workshop #01 (référence, non modifié).
- `staging` : zone de réception. Copie fidèle, tout en `TEXT`, des sorties KNIME
  (accepted, quarantine, rejected), avec traçabilité (`batch_id`, `source_file`, `loaded_at`).
- `trusted` : tables finales, mêmes règles que le Workshop #01 (PK, FK, CHECK, UNIQUE,
  FK composite pays-marché) plus `batch_id` et `loaded_at`.

Principe : staging accepte tout pour que les erreurs restent visibles ; trusted refuse tout ce qui est invalide.

## 2. Scripts (dans l'ordre)
| Fichier | Rôle |
|---|---|
| `database/staging/01_create_staging.sql` | schémas, `load_batch`, tables `stg_*` |
| `database/staging/02_load_staging.sql` | chargement des CSV KNIME avec `\copy` (psql) |
| `database/staging/03_create_trusted.sql` | tables `trusted.*` et `load_error_log` |
| `database/procedures/01_functions.sql` | conversions sûres (`fn_to_int`, `fn_to_numeric`, `fn_to_date`), journal, rapport |
| `database/procedures/02_procedures.sql` | `sp_load_*` et `sp_load_all` |
| `database/procedures/03_transaction_tools.sql` | `fn_row_counts`, `sp_load_all_strict` |
| `database/tests/transactions_demo.sql` | démonstrations COMMIT / ROLLBACK |

## 3. Chargement staging -> trusted
Les procédures lisent les lignes `ACCEPTED` une par une. Chaque `INSERT` est dans un bloc
`BEGIN ... EXCEPTION` : une ligne refusée par la base est annulée seule et écrite dans
`trusted.load_error_log` (SQLSTATE + message), le reste continue.
Les procédures ne font ni COMMIT ni ROLLBACK : l'appelant décide.

Résultat actuel (batch KNIME en cours) :
| Table | Acceptées KNIME | Chargées | Erreurs |
|---|---|---|---|
| countries | 3 | 3 | 0 |
| commodities | 18 | 18 | 0 |
| markets | 5 | 5 | 0 |
| price_observations | 2393 | 2093 | 300 |

Les 300 erreurs : 299 clés étrangères (23503, produits 5 et 9 non acceptés) et 1 NOT NULL (23502, observation 102, prix vide).
La base détecte donc des erreurs que KNIME avait laissées passer.

## 4. Transactions (livrable 07)
Script : `database/tests/transactions_demo.sql`. Trace : `evidence/transactions_log.txt`.
| Scénario | Résultat |
|---|---|
| 1. COMMIT | 2093 observations validées, 300 erreurs journalisées, données conservées |
| 2. ROLLBACK volontaire | tout à 0, y compris le journal d'erreurs |
| 3. Panne en cours de route | pays et produits chargés, erreur de clé étrangère sur `markets`, ROLLBACK : tout annulé (atomicité) |
| 4a. Chargement strict, tolérance 0 | 300 erreurs, `RAISE EXCEPTION`, ROLLBACK ; l'échec est tracé hors transaction dans `staging.load_batch` (statut FAILED) |
| 4b. Chargement strict, tolérance 300 | accepté et validé |

Deux stratégies : gestion ligne par ligne (on garde les bonnes lignes) ou tout-ou-rien (une erreur annule la transaction entière).
Le journal d'erreurs est écrit dans la même transaction : un ROLLBACK l'efface aussi, d'où la trace séparée de l'échec.

## 5. Limites connues
- Sorties KNIME à corriger (en cours, par Sara) : règle d'unité sur lait, œufs et huiles ; France rejetée ; produits 5 et 9 ; observation 102.
- `global_price_indices` : table `trusted` créée, mais pas de staging ni de chargement (pas de sortie KNIME).
- Chargement actuel = complet (INSERT). Le chargement incrémental est traité dans le livrable 06.
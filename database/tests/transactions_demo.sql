-- ============================================================
-- FoodWatch Workshop #02 - Démonstrations de transactions (livrable 07)
-- Fichier : database/tests/transactions_demo.sql
-- Lancer avec psql (PAS dans pgAdmin) pour garder toute la trace.
-- Les lignes "ERROR:" dans le résultat sont NORMALES : ce sont les échecs voulus.
-- Ne pas ajouter -v ON_ERROR_STOP=1 (sinon le script s'arrête au premier échec voulu).
-- ============================================================

\echo
\echo ==============================================================
\echo SCENARIO 0 - Préparation : trusted vide + choix du batch staging
\echo ==============================================================
TRUNCATE trusted.price_observations, trusted.markets, trusted.commodities,
         trusted.countries, trusted.load_error_log RESTART IDENTITY;
SELECT max(batch_id) AS batch FROM staging.load_batch WHERE status = 'SUCCESS' \gset
\echo Batch utilisé : :batch
SELECT * FROM trusted.fn_row_counts();

\echo
\echo ==============================================================
\echo SCENARIO 1 - COMMIT : le chargement est validé et devient durable
\echo (les lignes fautives sont journalisées, les bonnes lignes sont gardées)
\echo ==============================================================
BEGIN;
CALL trusted.sp_load_all(:batch);
\echo -- Dans la transaction (pas encore validé) :
SELECT * FROM trusted.fn_row_counts();
COMMIT;
\echo -- Après COMMIT (les données restent) :
SELECT * FROM trusted.fn_row_counts();
\echo -- Détail des erreurs journalisées :
SELECT sqlstate_code, count(*) AS nb FROM trusted.load_error_log GROUP BY sqlstate_code ORDER BY 1;

\echo
\echo ==============================================================
\echo SCENARIO 2 - ROLLBACK volontaire : on annule tout un chargement
\echo ==============================================================
TRUNCATE trusted.price_observations, trusted.markets, trusted.commodities,
         trusted.countries, trusted.load_error_log RESTART IDENTITY;
BEGIN;
CALL trusted.sp_load_all(:batch);
\echo -- Dans la transaction : les données sont là
SELECT * FROM trusted.fn_row_counts();
ROLLBACK;
\echo -- Après ROLLBACK : tout a disparu, y compris le journal des erreurs
SELECT * FROM trusted.fn_row_counts();

\echo
\echo ==============================================================
\echo SCENARIO 3 - ECHEC EN COURS DE ROUTE : pays et produits sont chargés,
\echo puis une erreur arrive sur markets => on annule TOUT (atomicité)
\echo ==============================================================
BEGIN;
CALL trusted.sp_load_countries(:batch);
CALL trusted.sp_load_commodities(:batch);
\echo -- État juste avant la panne : pays et produits sont chargés
SELECT * FROM trusted.fn_row_counts();
\echo -- Erreur voulue : un marché qui pointe vers un pays inexistant (clé étrangère)
INSERT INTO trusted.markets (market_id, market_name, country_id, market_type)
VALUES (999, 'Marché fantôme', 12345, 'Urban');
\echo -- La transaction est en état "aborted" : même un SELECT simple est refusé
SELECT 1;
ROLLBACK;
\echo -- Après ROLLBACK : pays et produits ont été annulés aussi
SELECT * FROM trusted.fn_row_counts();

\echo
\echo ==============================================================
\echo SCENARIO 4 - CHARGEMENT STRICT (tout ou rien) : refusé, puis accepté
\echo ==============================================================
\echo -- 4a) Tolérance 0 erreur : le chargement a 300 erreurs, donc ECHEC et ROLLBACK
BEGIN;
CALL trusted.sp_load_all_strict(:batch, 0);
ROLLBACK;
\echo -- Résultat : aucune ligne chargée :
SELECT * FROM trusted.fn_row_counts();
\echo -- On trace cet échec HORS de la transaction annulée (sinon la trace disparaîtrait) :
INSERT INTO staging.load_batch (status, finished_at, note)
VALUES ('FAILED', now(), 'Chargement strict du batch ' || :batch || ' annulé : trop d''erreurs (tolérance 0)');
SELECT batch_id, status, note FROM staging.load_batch ORDER BY batch_id DESC LIMIT 2;

\echo -- 4b) Tolérance 300 erreurs : le même chargement est accepté et validé
BEGIN;
CALL trusted.sp_load_all_strict(:batch, 300);
COMMIT;
SELECT * FROM trusted.fn_row_counts();
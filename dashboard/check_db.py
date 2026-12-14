"""Run from the project root:  python dashboard/check_db.py"""
import data

try:
    print("Source:", data.source_name())
    expected = {"price_observations": 10000, "countries": 5, "markets": 10, "commodities": 20, "global_price_indices": 250,
                "vw_bi_monthly_prices": 5000, "vw_bi_price_observations": 10000}
    for table, n in data.db_status().items():
        print(f"{table:28s}{n:>8}  {'OK' if n == expected[table] else 'UNEXPECTED (expected ' + str(expected[table]) + ')'}")
except Exception as e:
    print("FAILED:", e)
    print("Hints: PostgreSQL running? right password in dashboard/.env or backend/.env? views created with database/04_views.sql?")

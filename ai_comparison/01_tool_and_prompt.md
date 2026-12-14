**# AI-generated dashboard: tool and prompt**

**Tool used:** ChatGPT (OpenAI)

Build an interactive dashboard for decision-makers about food price monitoring, as ONE self-contained HTML file.

Context: FoodWatch, an analytics project that helps decision-makers identify essential food commodities with significant price increases or volatility, and prioritise monitoring and affordability measures. The audience is a General Executive and an IT Head, so keep it clear, with business value first.

Data (synthetic, attached as 5 CSV files): countries (country_id, country_name, currency_code, region), commodities (commodity_id, commodity_name, category, unit), markets (market_id, market_name, country_id, market_type), price_observations (observation_id, country_id, commodity_id, market_id, observation_date, price_local, currency_code, unit, price_usd_per_unit, price_type, data_origin), global_price_indices (observation_date, food_group, index_value). 10,000 monthly observations, 5 countries, 20 commodities, January 2022 to February 2026.

Requirements:
- Five pages: Overview, Price trends, Commodity analysis, Country and market comparison, Affordability indicators.
- KPI cards, commodity ranking by price increase and by volatility, month-over-month and year-over-year changes, unusual price movements.
- Do not compare raw local-currency prices across countries; explain the method used.
- Affordability indicators must be proxies with clearly stated assumptions, and must not claim to measure real household affordability.
- A food-themed visual design, clean and polished, with light interactivity (filters, toggles).
- A clear notice that all data is synthetic.

**## Exact prompt submitted**

**Paste here, unchanged, the first message sent to ChatGPT to generate `ai_generated_dashboard.html`.**

How to find it: open the ChatGPT conversation in which the file was produced (ChatGPT app or chatgpt.com, in your chat history, search "FoodWatch") and copy the first message of the conversation, word for word. Do not rewrite or improve it: the comparison is only valid if the prompt is the real one.

If you cannot find that conversation, regenerate the dashboard: open a NEW ChatGPT conversation, attach the five CSV files, send the prompt below, save the HTML that ChatGPT returns as `ai_generated_dashboard.html` (replace the file), copy the prompt below into this section, and then run `python ai_comparison/03_data_fidelity_check.py` to re-check the figures. If you regenerate it, also update the "Verified facts" in `02_critical_comparison.md` to match the new file.

> Build an interactive dashboard for decision-makers about food price monitoring, as a single self-contained HTML file. Problem: identify essential food commodities with significant price increases or volatility and prioritise monitoring. Data (synthetic): countries(country_id, country_name, currency_code, region), commodities(commodity_id, commodity_name, category, unit), markets(market_id, market_name, country_id, market_type), price_observations(observation_id, country_id, commodity_id, market_id, observation_date, price_local, currency_code, unit, price_usd_per_unit, price_type, data_origin), global_price_indices(observation_date, food_group, index_value). 10,000 monthly observations, 5 countries, 20 commodities, January 2022 to February 2026; the CSV files are attached. Provide five pages: overview, price trends, commodity analysis, country and market comparison, affordability proxies. Include KPI cards, a commodity ranking by increase and volatility, a country comparison that does not compare raw local currencies, a food theme, light interactivity, and a clear synthetic-data notice.
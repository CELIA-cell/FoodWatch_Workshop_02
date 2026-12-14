# Critical comparison: AI-generated dashboard vs our dashboard

**Concept.** An AI-generated dashboard is produced by providing a prompt and data or a database schema to a generative AI tool, which generates the dashboard code. It can accelerate development and produce a useful first version, but its analytical definitions, data accuracy, data connection and decision-support value must still be evaluated.

**Transparency.** The AI tool used to generate the standalone HTML dashboard was ChatGPT (OpenAI). Our own Streamlit dashboard was also developed with ChatGPT's assistance, through an iterative process involving requirements, code improvements, bug reports and validation. Therefore, this is not a comparison between AI and human development. It compares two different development approaches: a single-prompt, standalone HTML dashboard and an iterative, database-connected Streamlit application.

## Verified facts

| | Our dashboard (Streamlit + PostgreSQL) | AI-generated dashboard (ChatGPT + HTML) |
|---|---|---|
| Form | Python application (`dashboard/`), with five pages and sidebar navigation | One self-contained HTML file of approximately 160 KB, with five pages and custom navigation |
| Technologies | Python, Streamlit, Pandas and Plotly | HTML, CSS, JavaScript and Chart.js 4.4.1 |
| Data connection | PostgreSQL by default, reading the analytical views `vw_bi_monthly_prices` and `vw_bi_price_observations`. CSV mode is also supported | No live database connection. Data is embedded directly in the HTML file as a fixed snapshot |
| Data structure | Uses monthly aggregated data and individual price observations. The monthly view contains 5,000 country-commodity-month records | Uses embedded monthly price series for 5 countries and 20 commodities, together with market and international index series |
| Refresh | Data is cached for 10 minutes, with a manual reload button | Cannot refresh automatically or query new database records |
| Dependencies | Requires Python packages and PostgreSQL when running in database mode | No installation required, but Chart.js and Google Fonts are loaded from external URLs |
| Synthetic-data notice | Synthetic-data notice on the Overview page, with additional methodology notes on relevant pages | Persistent "SYNTHETIC DATA" notice in the dashboard header and methodology notes |
| Commodity analysis | Ranking, volatility analysis, risk map and most stable commodities | Ranking by price increase and volatility, risk map and composite risk score |
| Country and market comparison | Geographic map, indexed price trends, international index comparison and market price gaps | Average USD price comparison, market comparison and country-category heatmap |
| Affordability | Customizable reference basket, food pressure proxy, price-shock ratio and green/orange/red alert levels | Basket cost index, price pressure by category and a hypothetical purchasing-power scenario |
| Reproduction | Requires the project source code, configuration, dependencies and PostgreSQL or CSV data | Opens directly in a browser as one HTML file |
| Known limitations | Requires a running environment and database configuration. The risk map may have overlapping labels | Static data snapshot, no database refresh and some KPI formulas and calculation details are not fully documented |

## Comparison on the five criteria

| Criterion | Assessment |
|---|---|
| Analytical relevance | Both dashboards follow the same five-page structure and address food price monitoring. Our Streamlit version provides more direct database integration and separates monthly trends, commodity risk, country comparisons and affordability indicators. The HTML version provides a more compact executive overview with a watchlist and unusual price movements. |
| KPI selection | Both include price increases, volatility and affordability-related indicators. Our dashboard calculates cumulative changes, monthly changes, annual changes and price-shock ratios. The HTML dashboard adds a composite risk score based on the average percentile ranks of price increase and volatility, as well as an unusual-movement indicator based on standardized monthly changes. |
| Visual clarity | Both use a food-themed visual identity with cream, olive, tomato and gold colors. Streamlit uses Plotly charts and a sidebar layout, while the HTML version uses Chart.js and a custom navigation interface. Streamlit provides a geographic map and detailed comparison tables; the HTML version offers a compact overview and interactive charts. |
| Correctness and methodology | Both use synthetic data. Our dashboard reads analytical database views by default and includes a database row-count check. The HTML dashboard uses embedded data and fixed illustrative exchange rates. Both avoid direct comparisons of raw local-currency prices across countries by using USD values or indexed price changes. Numerical equivalence still requires verification against the original CSV files. |
| Decision-support value | Our dashboard provides configurable alert thresholds, green/orange/red affordability alert levels, a geographic view and market-level price gaps. The HTML dashboard provides a composite commodity risk score, a watchlist, unusual price movements and a hypothetical purchasing-power scenario. Each supports prioritisation from a different perspective. |

## What the AI-generated dashboard did well

- ChatGPT generated a complete five-page dashboard from a single detailed prompt.
- It produced a polished interface with a consistent food-themed design.
- It included useful executive KPIs, commodity rankings and a watchlist based on a composite risk score.
- It detected unusual monthly price movements using standardized changes.
- It provided interactive navigation, filters and visualizations in a single HTML file.
- It included affordability assumptions and clearly stated that its indicators do not measure real household affordability.
- It required no local Python installation or database configuration to open the HTML file.

## What we developed further in our Streamlit dashboard

- **Data connection:** We implemented a PostgreSQL-based data layer that reads analytical views directly from the database. We also added a CSV mode and a database status check.
- **Data management:** We separated the application logic from the data-access layer using `app.py` and `data.py`, making the project easier to maintain and extend.
- **Analytical visualizations:** We developed a geographic country comparison, indexed price evolution, an international index comparison and detailed market-level price gaps.
- **Commodity monitoring:** We implemented a risk map based on price increase and volatility, with rankings for the most volatile and most stable commodities.
- **Affordability indicators:** We developed a customizable reference basket, a 12-month food pressure proxy, a price-shock ratio and illustrative alert levels.
- **Decision support:** We added a configurable monthly alert threshold on the Overview page and country-specific alert levels on the Affordability page.
- **Reproducibility:** We organized the application into Python modules and included dependency and database configuration files, as well as a database-checking script.

## Methodological differences and limitations

Both dashboards use USD values or indexed changes when comparing countries, rather than directly comparing raw local-currency prices.

However, their affordability methodologies differ:

- **Streamlit:** Uses a customizable basket containing one unit of each selected commodity, priced in the country's local currency. It calculates the basket's evolution over time and a price-shock ratio. Its alert thresholds are illustrative.
- **HTML:** Uses a basket cost index based on one unit of each commodity in scope, expressed in USD. It also includes a hypothetical purchasing-power proxy based on a user-selected annual nominal income growth assumption.

Neither dashboard measures actual household affordability because the project does not contain household income, expenditure or survey data.

There are also differences in risk assessment:

- **Streamlit:** Uses a risk map comparing cumulative price increase and monthly volatility, with median reference lines to identify priority commodities.
- **HTML:** Calculates a composite risk score by averaging the percentile ranks of price increase and volatility, allowing commodities to be ranked according to both dimensions.

These approaches are complementary rather than identical.

## Conclusion

The comparison demonstrates that ChatGPT can rapidly generate a complete and visually polished dashboard from a detailed prompt. The AI-generated HTML version is particularly useful as a standalone executive visualization, with a compact overview, commodity watchlist, unusual price movement detection and a hypothetical purchasing-power scenario.

Our Streamlit dashboard goes further in terms of data integration and application structure. It connects to PostgreSQL by default, uses a separate data-access layer, provides a geographic and market-level analysis, and includes customizable monitoring and affordability indicators.

The main lesson is that generative AI can significantly accelerate dashboard development, but a useful decision-support application requires more than visual generation. Data integration, analytical definitions, methodological transparency, validation and maintainability remain essential parts of the development process.

Ultimately, the two dashboards demonstrate two complementary uses of AI-assisted development: rapid prototyping through a single prompt and iterative development of a more complete, database-connected analytical application.
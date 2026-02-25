select * from PortfolioProject..CovidDeaths;

-- total cases vs total deaths

select location, MAX(total_cases) as total_cases, MAX(total_deaths) as total_deaths
from PortfolioProject..CovidDeaths
where continent is not null
Group by location
order by MAX(total_cases) desc;


-- show the propability of dying in your country 

select cd.location, MAX(cd.total_deaths)/cd.population as prob_of_death
from PortfolioProject..CovidDeaths as cd
where location like '%states%'
group by cd.location, cd.population;




;WITH death_propability AS
(
    SELECT
        cd.location,
        MAX(cd.total_deaths) AS total_deaths,
        MAX(cd.population) AS population,
        (MAX(cd.total_cases) * 100.0 / MAX(cd.population)) AS infected_prop,
        (MAX(cd.total_deaths) * 100.0 / MAX(cd.population)) AS death_prop
    FROM PortfolioProject..CovidDeaths AS cd
    WHERE cd.continent IS NOT NULL
    GROUP BY cd.location
)
SELECT *
FROM death_propability
ORDER BY infected_prop DESC;



-- show continents with the highest death count per population

select *
from PortfolioProject..CovidDeaths
where continent is null;


select 
    location,
    population, 
    MAX(total_cases) as total_cases,
    max(total_deaths) as total_deaths
from PortfolioProject..CovidDeaths
where continent is null
group by location, population
order by max(total_deaths) desc;


-- shows percentage of population that has recived at least one vaccine
;WITH PopVaccination AS
(
    SELECT 
        dea.location, 
        dea.date, 
        dea.population, 
        vac.new_vaccinations,

        SUM(vac.new_vaccinations) 
        OVER (
            PARTITION BY dea.location 
            ORDER BY dea.date
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS total_vaccination

    FROM PortfolioProject..CovidDeaths AS dea
    JOIN PortfolioProject..CovidVaccination AS vac
        ON dea.location = vac.location 
        AND dea.date = vac.date

    WHERE dea.continent IS NOT NULL
)

SELECT 
    location, 
    date, 
    population,
    new_vaccinations,
    total_vaccination,
    (CAST(total_vaccination AS FLOAT) / population) * 100 AS vaccinPercent

FROM PopVaccination
WHERE total_vaccination IS NOT NULL
ORDER BY location, date;


CREATE VIEW PercentPopulationVaccinated AS
SELECT
    dea.continent, 
    dea.location, 
    dea.date, 
    dea.population,

    ISNULL(vac.new_vaccinations, 0) AS new_vaccination,

    SUM(ISNULL(vac.new_vaccinations, 0))
    OVER (
        PARTITION BY dea.location
        ORDER BY dea.date
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS RollingPeopleVaccinated

FROM PortfolioProject..CovidDeaths AS dea
JOIN PortfolioProject..CovidVaccination AS vac
    ON dea.location = vac.location 
    AND dea.date = vac.date 
WHERE dea.continent IS NOT NULL;

-- create temp table with important columsn 
;
SELECT 
    date , CAST(date AS DATE)
FROM 
    PortfolioProject..CovidDeaths
;

ALTER TABLE PortfolioProject..CovidDeaths
ALTER COLUMN date DATE;

ALTER TABLE PortfolioProject..CovidVaccination
ALTER COLUMN date DATE;




;
DROP TABLE IF EXISTS #TempCovid;
SELECT
    dea.continent,
    dea.location,
    dea.population,
    dea.date,
    ISNULL(dea.new_cases,0) AS new_cases, 
    ISNULL(dea.total_cases, 0) AS total_cases ,
    ISNULL(vac.new_vaccinations, 0) AS new_vaccinations, 
    ISNULL(vac.total_vaccinations, 0) AS total_vaccinations

INTO #TempCovid
FROM PortfolioProject..CovidDeaths AS dea
JOIN PortfolioProject..CovidVaccination AS vac
    ON dea.location = vac.location 
    AND dea.date = vac.date

;
-- Show vaccination rate by continent
WITH CTE AS(

select 
    continent,
    location,
    population, 
    MAX(total_vaccinations) as total_vaccinations,
    (MAX(CAST(total_vaccinations AS FLOAT)) / MAX(population)) * 100 AS 'Vaccination rate by continent'


from #TempCovid
group by continent,location, population
)
select * from CTE
where continent is null and population is not null
order by 'Vaccination rate by continent' desc;

-- Rank countries by vaccination
WITH CTE AS (
select 
    *,
    ROW_NUMBER() OVER(PARTITION BY location ORDER BY date DESC) AS RowNumber
from #TempCovid
where continent is not null
)
SELECT *,
    DENSE_RANK() OVER(ORDER BY total_vaccinations DESC) AS vaccination_rank
FROM CTE
WHERE RowNumber = 1;



-- Show top 10 per month
CREATE VIEW top_10_countries_per_month AS
WITH CTE AS 
(
SELECT 
    location,
    total_vaccinations,
    YEAR(date) AS date_year,
    MONTH(date) AS date_month,
    ROW_NUMBER() OVER(
        PARTITION BY location, YEAR(date) 
        ORDER BY total_vaccinations DESC, date ASC
        ) AS row_no

FROM #TempCovid
WHERE continent IS NOT NULL
)
SELECT 
    location,
    date_year, 
    date_month,
    total_vaccinations,
    ROW_NUMBER() OVER(
    ORDER BY date_year, date_month, total_vaccinations DESC) AS row_n
FROM CTE
WHERE row_no < 11 
AND total_vaccinations <> 0






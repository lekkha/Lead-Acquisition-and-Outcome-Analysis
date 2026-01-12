CREATE DATABASE leadanalysisdb;
USE leadanalysisdb;
show tables from leadanalysisdb;
alter table `analyst_case_study_dataset_1_(1)` rename to leadanalysisdata;

select * from leadanalysisdata;

select count(CallStatus) from leadanalysisdata where CallStatus is null or CallStatus = '';

select LeadCreated , 
case
	when CallStatus is null or CallStatus = '' then 'Unknown'
    when CallStatus = 'Closed' then 'Closed'
    when CallStatus in ('EP Sent', 'EP Received' , 'EP Confirmed' )  then 'GoodLead'
    else 'BadLead'
    end as Categorized_Call_Status
from leadanalysisdata;

ALTER TABLE leadanalysisdata ADD COLUMN Categorized_Call_Status VARCHAR(50);

set sql_safe_updates =0 ;

UPDATE leadanalysisdata
SET Categorized_Call_Status = 
case
	when CallStatus is null or CallStatus = '' then 'Unknown'
    when CallStatus = 'Closed' then 'Closed'
    when CallStatus in ('EP Sent', 'EP Received' , 'EP Confirmed' )  then 'GoodLead'
    else 'BadLead'
end;

-- Q1 LEAD QUALITY VARAINCE TREND
WITH MonthlyData AS (
    SELECT 
        DATE_FORMAT(STR_TO_DATE(LeadCreated, '%m/%d/%Y'), '%Y-%m') AS MONTH,
        COUNT(*) AS Total_leads,
        SUM(CASE WHEN Categorized_Call_Status = 'Closed' THEN 1 ELSE 0 END) AS Closed_Cnt,
        SUM(CASE WHEN Categorized_Call_Status = 'GoodLead' THEN 1 ELSE 0 END) AS GoodLead_Cnt,
        SUM(CASE WHEN Categorized_Call_Status = 'BadLead' THEN 1 ELSE 0 END) AS BadLead_Cnt,
        SUM(CASE WHEN Categorized_Call_Status = 'Unknown' THEN 1 ELSE 0 END) AS Unknown_Cnt
    FROM leadanalysisdata 
    GROUP BY MONTH
)
SELECT 
    MONTH,
    Total_leads,
    -- Lead Variance %
    ROUND((Total_leads - LAG(Total_leads) OVER (ORDER BY MONTH)) * 100 / 
          NULLIF(LAG(Total_leads) OVER (ORDER BY MONTH), 0), 2) AS lead_variance_pct,
    
    -- Closed Leads % and Variance %
    ROUND(Closed_Cnt * 100 / Total_leads, 2) AS closed_percent,
    ROUND((Closed_Cnt - LAG(Closed_Cnt) OVER (ORDER BY MONTH)) * 100 / 
          NULLIF(LAG(Closed_Cnt) OVER (ORDER BY MONTH), 0), 2) AS Closed_Variance_pct,
          
    -- Good Leads % and Variance %
    ROUND(GoodLead_Cnt * 100 / Total_leads, 2) AS GoodLead_percent,
    ROUND((GoodLead_Cnt - LAG(GoodLead_Cnt) OVER (ORDER BY MONTH)) * 100 / 
          NULLIF(LAG(GoodLead_Cnt) OVER (ORDER BY MONTH), 0), 2) AS GoodLead_Variance_pct,
    
    -- Bad Leads % and Variance %
    ROUND(BadLead_Cnt * 100 / Total_leads, 2) AS BadLead_percent,
    ROUND((BadLead_Cnt - LAG(BadLead_Cnt) OVER (ORDER BY MONTH)) * 100 / 
          NULLIF(LAG(BadLead_Cnt) OVER (ORDER BY MONTH), 0), 2) AS BadLead_Variance_pct,

    ROUND(Unknown_Cnt * 100 / Total_leads, 2) AS Unknown_percent
FROM MonthlyData
ORDER BY MONTH;
    
-- Does Widget Name affect lead quality 

-- Distinct WidgetName
SELECT DISTINCT WidgetName FROM leadanalysisdata WHERE WidgetName IS NOT NULL ORDER BY WidgetName;

-- extracting Lead conversion using only name while keeping size as a deal breaker
SELECT 
	CASE
		WHEN WidgetName NOT LIKE '%-%-%-%-%' THEN 'Standard'
        ELSE SUBSTRING(WidgetName, LENGTH(SUBSTRING_INDEX(WidgetName, '-', 4)) +2)
	END as DESIGN_NAME,
    SUBSTRING_INDEX(SUBSTRING_INDEX(WidgetName, '-', 2) , '-', -1) as SIZE,
    COUNT(*) AS TOTAL_LEADS,
    ROUND(SUM(CASE WHEN CallStatus = 'Closed' THEN 1 ELSE 0 END) * 100 / COUNT(*), 2) AS CLOSED_PCT,
    ROUND(SUM(CASE WHEN CallStatus IN ('EP Sent', 'EP Received' , 'EP Confirmed') THEN 1 ELSE 0 END) * 100 / COUNT(*), 2) AS GOOD_LEAD_PCT,
    ROUND(SUM(CASE WHEN CallStatus is null or CallStatus = '' THEN 1 ELSE 0 END) * 100 / COUNT(*), 2) AS UNKNOWN_PCT,
    ROUND(
    (COUNT(*) 
    - SUM(CASE WHEN CallStatus = 'Closed' THEN 1 ELSE 0 END) 
    - SUM(CASE WHEN CallStatus IN ('EP Sent', 'EP Received' , 'EP Confirmed') THEN 1 ELSE 0 END) 
    - SUM(CASE WHEN CallStatus is null or CallStatus = '' THEN 1 ELSE 0 END)
    ) / COUNT(*) , 2 ) AS BAD_LEAD_PCT
FROM leadanalysisdata
GROUP BY 1,2
ORDER BY 1,2;

-- Deep diving -> Analyzing impact of size, Form Structure (Pages)[ 1DC/2DC], WidgetName on leadconverstion 

-- Size
SELECT SUBSTRING_INDEX(SUBSTRING_INDEX(WidgetName, '-' , 2) , '-' , -1) AS SIZE,
    COUNT(*) AS TOTAL_LEADS,
    ROUND(SUM(CASE WHEN CallStatus = 'Closed' THEN 1 ELSE 0 END) * 100 / COUNT(*), 2) AS CLOSED_PCT,
    ROUND(SUM(CASE WHEN CallStatus IN ('EP Sent', 'EP Received' , 'EP Confirmed') THEN 1 ELSE 0 END) * 100 / COUNT(*), 2) AS GOOD_LEAD_PCT,
    ROUND(SUM(CASE WHEN CallStatus is null or CallStatus = '' THEN 1 ELSE 0 END) * 100 / COUNT(*), 2) AS UNKNOWN_PCT,
    ROUND(
    (COUNT(*) 
    - SUM(CASE WHEN CallStatus = 'Closed' THEN 1 ELSE 0 END) 
    - SUM(CASE WHEN CallStatus IN ('EP Sent', 'EP Received' , 'EP Confirmed') THEN 1 ELSE 0 END) 
    - SUM(CASE WHEN CallStatus is null or CallStatus = '' THEN 1 ELSE 0 END)
    ) / COUNT(*) , 2 ) AS BAD_LEAD_PCT
FROM leadanalysisdata
GROUP BY 1
ORDER BY 2;

-- Form structure 
SELECT SUBSTRING_INDEX(SUBSTRING_INDEX(WidgetName, '-', 4), '-' , -1) AS PAGES,
    COUNT(*) AS TOTAL_LEADS,
    ROUND(SUM(CASE WHEN CallStatus = 'Closed' THEN 1 ELSE 0 END) * 100 / COUNT(*), 2) AS CLOSED_PCT,
    ROUND(SUM(CASE WHEN CallStatus IN ('EP Sent', 'EP Received' , 'EP Confirmed') THEN 1 ELSE 0 END) * 100 / COUNT(*), 2) AS GOOD_LEAD_PCT,
    ROUND(SUM(CASE WHEN CallStatus is null or CallStatus = '' THEN 1 ELSE 0 END) * 100 / COUNT(*), 2) AS UNKNOWN_PCT,
    ROUND(
    (COUNT(*) 
    - SUM(CASE WHEN CallStatus = 'Closed' THEN 1 ELSE 0 END) 
    - SUM(CASE WHEN CallStatus IN ('EP Sent', 'EP Received' , 'EP Confirmed') THEN 1 ELSE 0 END) 
    - SUM(CASE WHEN CallStatus is null or CallStatus = '' THEN 1 ELSE 0 END)
    ) / COUNT(*) , 2 ) AS BAD_LEAD_PCT
FROM leadanalysisdata
GROUP BY 1
ORDER BY 2;


-- State 
SELECT STATE, 
    COUNT(*) AS TOTAL_LEADS,
    ROUND(SUM(CASE WHEN CallStatus = 'Closed' THEN 1 ELSE 0 END) * 100 / COUNT(*), 2) AS CLOSED_PCT,
    ROUND(SUM(CASE WHEN CallStatus IN ('EP Sent', 'EP Received' , 'EP Confirmed') THEN 1 ELSE 0 END) * 100 / COUNT(*), 2) AS GOOD_LEAD_PCT,
    ROUND(SUM(CASE WHEN CallStatus is null or CallStatus = '' THEN 1 ELSE 0 END) * 100 / COUNT(*), 2) AS UNKNOWN_PCT,
    ROUND(
    (COUNT(*) 
    - SUM(CASE WHEN CallStatus = 'Closed' THEN 1 ELSE 0 END) 
    - SUM(CASE WHEN CallStatus IN ('EP Sent', 'EP Received' , 'EP Confirmed') THEN 1 ELSE 0 END) 
    - SUM(CASE WHEN CallStatus is null or CallStatus = '' THEN 1 ELSE 0 END)
    ) / COUNT(*) , 2 ) AS BAD_LEAD_PCT
FROM leadanalysisdata
GROUP BY 1
ORDER BY 2 DESC;

-- DEBT LEVEL 
SELECT DebtLevel,
    COUNT(*) AS TOTAL_LEADS,
    SUM(CASE WHEN CallStatus = 'Closed' THEN 1 ELSE 0 END) AS CLOSED,
    ROUND(SUM(CASE WHEN CallStatus = 'Closed' THEN 1 ELSE 0 END) * 100 / COUNT(*), 2) AS CLOSED_PCT,
    ROUND(SUM(CASE WHEN CallStatus IN ('EP Sent', 'EP Received' , 'EP Confirmed') THEN 1 ELSE 0 END) * 100 / COUNT(*), 2) AS GOOD_LEAD_PCT,
    ROUND(SUM(CASE WHEN CallStatus is null or CallStatus = '' THEN 1 ELSE 0 END) * 100 / COUNT(*), 2) AS UNKNOWN_PCT,
    ROUND(
    (COUNT(*) 
    - SUM(CASE WHEN CallStatus = 'Closed' THEN 1 ELSE 0 END) 
    - SUM(CASE WHEN CallStatus IN ('EP Sent', 'EP Received' , 'EP Confirmed') THEN 1 ELSE 0 END) 
    - SUM(CASE WHEN CallStatus is null or CallStatus = '' THEN 1 ELSE 0 END)
    ) / COUNT(*) , 2 ) AS BAD_LEAD_PCT
FROM leadanalysisdata
GROUP BY 1
ORDER BY 2 DESC;



SELECT DISTINCT DebtLevel FROM leadanalysisdata;

SELECT STATE, 
COUNT(*) AS TOTAL_LEADS,
SUM(CASE WHEN CallStatus = 'Closed' THEN 1 ELSE 0 END) AS CLOSED,
ROUND(SUM(CASE WHEN DebtLevel = '20001-30000' THEN 1 ELSE 0 END) / COUNT(DebtLevel) , 2)  AS '20001-30000',
ROUND(SUM(CASE WHEN DebtLevel = '30001-50000' THEN 1 ELSE 0 END) / COUNT(DebtLevel) , 2)  AS '30001-50000',
ROUND(SUM(CASE WHEN DebtLevel = '15001-20000' THEN 1 ELSE 0 END) / COUNT(DebtLevel) , 2)  AS '15001-20000',
ROUND(SUM(CASE WHEN DebtLevel = '10001-15000' THEN 1 ELSE 0 END) / COUNT(DebtLevel) , 2)  AS '10001-15000',
ROUND(SUM(CASE WHEN DebtLevel = '7500-10000' THEN 1 ELSE 0 END) / COUNT(DebtLevel) , 2)  AS '7500-10000',
ROUND(SUM(CASE WHEN DebtLevel = '50001-70000' THEN 1 ELSE 0 END) / COUNT(DebtLevel) , 2)  AS '50001-70000' 
FROM leadanalysisdata
GROUP BY 1
ORDER BY 2;

-- Analyzing the where the add was being shown 
-- Partner 
SELECT
	UPPER(Partner) AS PARTNER_NAME,
    COUNT(*) AS TOTAL_LEADS,
    SUM(CASE WHEN CallStatus = 'Closed' THEN 1 ELSE 0 END) AS CLOSED,
    ROUND(SUM(CASE WHEN CallStatus = 'Closed' THEN 1 ELSE 0 END) * 100 / COUNT(*), 2) AS CLOSED_PCT,
    ROUND(SUM(CASE WHEN CallStatus IN ('EP Sent', 'EP Received' , 'EP Confirmed') THEN 1 ELSE 0 END) * 100 / COUNT(*), 2) AS GOOD_LEAD_PCT,
    ROUND(SUM(CASE WHEN CallStatus is null or CallStatus = '' THEN 1 ELSE 0 END) * 100 / COUNT(*), 2) AS UNKNOWN_PCT,
    ROUND(
    (COUNT(*) 
    - SUM(CASE WHEN CallStatus = 'Closed' THEN 1 ELSE 0 END) 
    - SUM(CASE WHEN CallStatus IN ('EP Sent', 'EP Received' , 'EP Confirmed') THEN 1 ELSE 0 END) 
    - SUM(CASE WHEN CallStatus is null or CallStatus = '' THEN 1 ELSE 0 END)
    ) / COUNT(*) , 2 ) AS BAD_LEAD_PCT
FROM leadanalysisdata
GROUP BY 1
ORDER BY 2 DESC;

SELECT
	UPPER(Partner) AS PARTNER_NAME,
    UPPER(MarketingCampaign) AS MarketingCampaign,
    COUNT(*) AS TOTAL_LEADS,
    SUM(CASE WHEN CallStatus = 'Closed' THEN 1 ELSE 0 END) AS CLOSED,
    ROUND(SUM(CASE WHEN CallStatus = 'Closed' THEN 1 ELSE 0 END) * 100 / COUNT(*), 2) AS CLOSED_PCT,
    ROUND(SUM(CASE WHEN CallStatus IN ('EP Sent', 'EP Received' , 'EP Confirmed') THEN 1 ELSE 0 END) * 100 / COUNT(*), 2) AS GOOD_LEAD_PCT,
    ROUND(SUM(CASE WHEN CallStatus is null or CallStatus = '' THEN 1 ELSE 0 END) * 100 / COUNT(*), 2) AS UNKNOWN_PCT,
    ROUND(
    (COUNT(*) 
    - SUM(CASE WHEN CallStatus = 'Closed' THEN 1 ELSE 0 END) 
    - SUM(CASE WHEN CallStatus IN ('EP Sent', 'EP Received' , 'EP Confirmed') THEN 1 ELSE 0 END) 
    - SUM(CASE WHEN CallStatus is null or CallStatus = '' THEN 1 ELSE 0 END)
    ) / COUNT(*) , 2 ) AS BAD_LEAD_PCT
FROM leadanalysisdata
GROUP BY 1,2
ORDER BY 1;

SELECT 
        CASE 
            WHEN UPPER(MarketingCampaign) LIKE '%HOLDING TANK%' THEN 'Holding Tank'
            WHEN UPPER(MarketingCampaign) LIKE '%VOLUME%' THEN 'Volume'
            WHEN UPPER(MarketingCampaign) LIKE '%CREDIT%' THEN 'Credit Services'
            WHEN UPPER(MarketingCampaign) LIKE '%STATE%' THEN 'State Targeted'
            WHEN UPPER(MarketingCampaign) LIKE '%CONSOLIDATION%' THEN 'Consolidation'
            WHEN UPPER(MarketingCampaign) LIKE '%DEBTREDUCTIONINC%' THEN 'Branded'
            WHEN MarketingCampaign IS NULL THEN 'Unlabeled'
            ELSE 'Other'
        END AS Campaign_Strategy,
	COUNT(*) AS TOTAL_LEADS,
    SUM(CASE WHEN CallStatus = 'Closed' THEN 1 ELSE 0 END) AS CLOSED,
    ROUND(SUM(CASE WHEN CallStatus = 'Closed' THEN 1 ELSE 0 END) * 100 / COUNT(*), 2) AS CLOSED_PCT,
    ROUND(SUM(CASE WHEN CallStatus IN ('EP Sent', 'EP Received' , 'EP Confirmed') THEN 1 ELSE 0 END) * 100 / COUNT(*), 2) AS GOOD_LEAD_PCT
FROM leadanalysisdata
GROUP BY 1
ORDER BY 2;

WITH CategorizedData AS (
    SELECT 
		State,
        CallStatus,
        CASE 
            WHEN UPPER(MarketingCampaign) LIKE '%HOLDING TANK%' THEN 'Holding Tank'
            WHEN UPPER(MarketingCampaign) LIKE '%VOLUME%' THEN 'Volume'
            WHEN UPPER(MarketingCampaign) LIKE '%CREDIT%' THEN 'Credit Services'
            WHEN UPPER(MarketingCampaign) LIKE '%STATE%' THEN 'State Targeted'
            WHEN UPPER(MarketingCampaign) LIKE '%CONSOLIDATION%' THEN 'Consolidation'
            WHEN UPPER(MarketingCampaign) LIKE '%DEBTREDUCTIONINC%' THEN 'Branded'
            WHEN MarketingCampaign IS NULL THEN 'Unlabeled'
            ELSE 'Other'
        END AS Campaign_Strategy
    FROM leadanalysisdata
)
SELECT 
    State,
    Campaign_Strategy,
    COUNT(*) AS Total_Leads,
    SUM(CASE WHEN CallStatus = 'Closed' THEN 1 ELSE 0 END) AS Closed_Sales,
    ROUND(100.0 * SUM(CASE WHEN CallStatus = 'Closed' THEN 1 ELSE 0 END) / COUNT(*), 2) AS Close_Rate_Pct
FROM CategorizedData
GROUP BY State, Campaign_Strategy
-- Filtering for 'Statistical Significance' (Minimum 10 leads)
HAVING COUNT(*) >= 10
ORDER BY Close_Rate_Pct DESC
LIMIT 15;

SELECT
	UPPER(Partner) AS PARTNER_NAME,
    UPPER(MarketingCampaign) AS MarketingCampaign,
    UPPER(AdGroup) AS AdGroup,
    COUNT(*) AS TOTAL_LEADS,
    SUM(CASE WHEN CallStatus = 'Closed' THEN 1 ELSE 0 END) AS CLOSED,
    ROUND(SUM(CASE WHEN CallStatus = 'Closed' THEN 1 ELSE 0 END) * 100 / COUNT(*), 2) AS CLOSED_PCT,
    ROUND(SUM(CASE WHEN CallStatus IN ('EP Sent', 'EP Received' , 'EP Confirmed') THEN 1 ELSE 0 END) * 100 / COUNT(*), 2) AS GOOD_LEAD_PCT,
    ROUND(SUM(CASE WHEN CallStatus is null or CallStatus = '' THEN 1 ELSE 0 END) * 100 / COUNT(*), 2) AS UNKNOWN_PCT,
    ROUND(
    (COUNT(*) 
    - SUM(CASE WHEN CallStatus = 'Closed' THEN 1 ELSE 0 END) 
    - SUM(CASE WHEN CallStatus IN ('EP Sent', 'EP Received' , 'EP Confirmed') THEN 1 ELSE 0 END) 
    - SUM(CASE WHEN CallStatus is null or CallStatus = '' THEN 1 ELSE 0 END)
    ) / COUNT(*) , 2 ) AS BAD_LEAD_PCT
FROM leadanalysisdata
GROUP BY 1,2,3
ORDER BY 1;

SELECT
	AdvertiserCampaignName,
    COUNT(*) AS TOTAL_LEADS,
    SUM(CASE WHEN CallStatus = 'Closed' THEN 1 ELSE 0 END) AS CLOSED,
    ROUND(SUM(CASE WHEN CallStatus = 'Closed' THEN 1 ELSE 0 END) * 100 / COUNT(*), 2) AS CLOSED_PCT,
    ROUND(SUM(CASE WHEN CallStatus IN ('EP Sent', 'EP Received' , 'EP Confirmed') THEN 1 ELSE 0 END) * 100 / COUNT(*), 2) AS GOOD_LEAD_PCT,
    ROUND(SUM(CASE WHEN CallStatus is null or CallStatus = '' THEN 1 ELSE 0 END) * 100 / COUNT(*), 2) AS UNKNOWN_PCT,
    ROUND(
    (COUNT(*) 
    - SUM(CASE WHEN CallStatus = 'Closed' THEN 1 ELSE 0 END) 
    - SUM(CASE WHEN CallStatus IN ('EP Sent', 'EP Received' , 'EP Confirmed') THEN 1 ELSE 0 END) 
    - SUM(CASE WHEN CallStatus is null or CallStatus = '' THEN 1 ELSE 0 END)
    ) / COUNT(*) , 2 ) AS BAD_LEAD_PCT
FROM leadanalysisdata
GROUP BY 1
ORDER BY 2;

SELECT
	PublisherCampaignName,
    COUNT(*) AS TOTAL_LEADS,
    SUM(CASE WHEN CallStatus = 'Closed' THEN 1 ELSE 0 END) AS CLOSED,
    ROUND(SUM(CASE WHEN CallStatus = 'Closed' THEN 1 ELSE 0 END) * 100 / COUNT(*), 2) AS CLOSED_PCT,
    ROUND(SUM(CASE WHEN CallStatus IN ('EP Sent', 'EP Received' , 'EP Confirmed') THEN 1 ELSE 0 END) * 100 / COUNT(*), 2) AS GOOD_LEAD_PCT,
    ROUND(SUM(CASE WHEN CallStatus is null or CallStatus = '' THEN 1 ELSE 0 END) * 100 / COUNT(*), 2) AS UNKNOWN_PCT,
    ROUND(
    (COUNT(*) 
    - SUM(CASE WHEN CallStatus = 'Closed' THEN 1 ELSE 0 END) 
    - SUM(CASE WHEN CallStatus IN ('EP Sent', 'EP Received' , 'EP Confirmed') THEN 1 ELSE 0 END) 
    - SUM(CASE WHEN CallStatus is null or CallStatus = '' THEN 1 ELSE 0 END)
    ) / COUNT(*) , 2 ) AS BAD_LEAD_PCT
FROM leadanalysisdata
GROUP BY 1
ORDER BY 2;


SELECT
	PublisherZoneName,
    CASE WHEN WidgetName NOT LIKE '%-%-%-%-%' THEN 'Standard' 
    ELSE SUBSTRING(WidgetName, LENGTH(SUBSTRING_INDEX(WidgetName, '-', 4)) +2 ) END AS ADNAME,
    COUNT(*) AS TOTAL_LEADS,
    SUM(CASE WHEN CallStatus = 'Closed' THEN 1 ELSE 0 END) AS CLOSED,
    ROUND(SUM(CASE WHEN CallStatus = 'Closed' THEN 1 ELSE 0 END) * 100 / COUNT(*), 2) AS CLOSED_PCT,
    ROUND(SUM(CASE WHEN CallStatus IN ('EP Sent', 'EP Received' , 'EP Confirmed') THEN 1 ELSE 0 END) * 100 / COUNT(*), 2) AS GOOD_LEAD_PCT,
    ROUND(SUM(CASE WHEN CallStatus is null or CallStatus = '' THEN 1 ELSE 0 END) * 100 / COUNT(*), 2) AS UNKNOWN_PCT,
    ROUND(
    (COUNT(*) 
    - SUM(CASE WHEN CallStatus = 'Closed' THEN 1 ELSE 0 END) 
    - SUM(CASE WHEN CallStatus IN ('EP Sent', 'EP Received' , 'EP Confirmed') THEN 1 ELSE 0 END) 
    - SUM(CASE WHEN CallStatus is null or CallStatus = '' THEN 1 ELSE 0 END)
    ) / COUNT(*) , 2 ) AS BAD_LEAD_PCT
FROM leadanalysisdata
GROUP BY 1,2
ORDER BY 3;


SELECT  
        CASE 
            -- Search Intent
            WHEN LOWER(ReferralDomain) IN ('www.google.com', 'search.yahoo.com', 'www.bing.com', 'search.aol.com', 'www.ask.com', 'www.webcrawler.com', 'search.mywebsearch.com', 'searchportal.information.com') THEN 'Search Engines'
            -- Display/Passive Intent
            WHEN LOWER(ReferralDomain) IN ('googleads.g.doubleclick.net', 'pagead2.googlesyndication.com') THEN 'Ad Networks'
            -- Research/Article Intent
            WHEN LOWER(ReferralDomain) IN ('ezinearticles.com', 'www.ehow.com', 'www.findstuff.com', 'www.soyouwanna.com') THEN 'Content/Info Sites'
            -- Email Marketing
            WHEN LOWER(ReferralDomain) LIKE '%mail%' OR ReferralDomain LIKE '%webmail%' THEN 'Email'
            -- Nulls
            WHEN ReferralDomain IS NULL THEN 'Direct/Unknown'
            ELSE 'Other Referrals'
        END AS DomainCategory
    FROM leadanalysisdata; 
    
ALTER TABLE leadanalysisdata ADD COLUMN Categorized_ReferalDomain VARCHAR(250);

UPDATE leadanalysisdata
SET Categorized_ReferalDomain = 
        CASE 
            -- Search Intent
            WHEN LOWER(ReferralDomain) IN ('www.google.com', 'search.yahoo.com', 'www.bing.com', 'search.aol.com', 'www.ask.com', 'www.webcrawler.com', 'search.mywebsearch.com', 'searchportal.information.com') THEN 'Search Engines'
            -- Display/Passive Intent
            WHEN LOWER(ReferralDomain) IN ('googleads.g.doubleclick.net', 'pagead2.googlesyndication.com') THEN 'Ad Networks'
            -- Research/Article Intent
            WHEN LOWER(ReferralDomain) IN ('ezinearticles.com', 'www.ehow.com', 'www.findstuff.com', 'www.soyouwanna.com') THEN 'Content/Info Sites'
            -- Email Marketing
            WHEN LOWER(ReferralDomain) LIKE '%mail%' OR ReferralDomain LIKE '%webmail%' THEN 'Email'
            -- Nulls
            WHEN ReferralDomain IS NULL THEN 'Direct/Unknown'
            ELSE 'Other Referrals'
        END ; 
        
-- Refereal domain analysis 
SELECT
	Categorized_ReferalDomain,
    COUNT(*) AS TOTAL_LEADS,
    SUM(CASE WHEN CallStatus = 'Closed' THEN 1 ELSE 0 END) AS CLOSED,
    ROUND(SUM(CASE WHEN CallStatus = 'Closed' THEN 1 ELSE 0 END) * 100 / COUNT(*), 2) AS CLOSED_PCT,
    ROUND(SUM(CASE WHEN CallStatus IN ('EP Sent', 'EP Received' , 'EP Confirmed') THEN 1 ELSE 0 END) * 100 / COUNT(*), 2) AS GOOD_LEAD_PCT
FROM leadanalysisdata
GROUP BY 1
ORDER BY 2 DESC;

SELECT
	UPPER(Partner),
	Categorized_ReferalDomain,
    COUNT(*) AS TOTAL_LEADS,
    SUM(CASE WHEN CallStatus = 'Closed' THEN 1 ELSE 0 END) AS CLOSED,
    ROUND(SUM(CASE WHEN CallStatus = 'Closed' THEN 1 ELSE 0 END) * 100 / COUNT(*), 2) AS CLOSED_PCT,
    ROUND(SUM(CASE WHEN CallStatus IN ('EP Sent', 'EP Received' , 'EP Confirmed') THEN 1 ELSE 0 END) * 100 / COUNT(*), 2) AS GOOD_LEAD_PCT
FROM leadanalysisdata
GROUP BY 1,2
ORDER BY 1,2 DESC;


SELECT 
    CASE 
        -- Cluster 3: Education & Student Loans (Niche/Trap)
        WHEN LOWER(Keyword) LIKE '%student%' OR LOWER(Keyword) LIKE '%college%' OR LOWER(Keyword) LIKE '%education%' 
            THEN 'Student/Education'
        -- Cluster 1: Debt Settlement & Negotiation (High Intent)
        WHEN LOWER(Keyword) LIKE '%settl%' OR LOWER(Keyword) LIKE '%negotiat%' OR LOWER(Keyword) LIKE '%mediation%' 
             OR LOWER(Keyword) LIKE '%rescue%' OR LOWER(Keyword) LIKE '%buster%'
            THEN 'Settlement/Negotiation'
        -- Cluster 2: Debt Consolidation (Structural Intent)
        WHEN LOWER(Keyword) LIKE '%consolidat%' 
            THEN 'Consolidation'
        -- Cluster 5: Crisis & Legal Protection (Desperate Intent)
        WHEN LOWER(Keyword) LIKE '%collector%' OR LOWER(Keyword) LIKE '%harass%' OR LOWER(Keyword) LIKE '%law%' 
             OR LOWER(Keyword) LIKE '%court%' OR LOWER(Keyword) LIKE '%arbitration%' OR LOWER(Keyword) LIKE '%bankruptcy%' OR LOWER(Keyword) LIKE '%default%'
            THEN 'Crisis/Legal'
        -- Cluster 4: "Magic Bullet" / High-Urgency (High Risk)
        WHEN LOWER(Keyword) LIKE '%erase%' OR LOWER(Keyword) LIKE '%eliminat%' OR LOWER(Keyword) LIKE '%cure%' 
             OR LOWER(Keyword) LIKE '%grant%' OR LOWER(Keyword) LIKE '%bailout%' OR LOWER(Keyword) LIKE '%msnbc%'
            THEN 'Magic Bullet/Grants'
        -- Cluster 6: Maintenance & Repair (Top-of-Funnel)
        WHEN LOWER(Keyword) LIKE '%fix%' OR LOWER(Keyword) LIKE '%repair%' OR LOWER(Keyword) LIKE '%calculator%' 
             OR LOWER(Keyword) LIKE '%advice%' OR LOWER(Keyword) LIKE '%lower%' OR LOWER(Keyword) LIKE '%reduce%'
            THEN 'Maintenance/Repair'
		WHEN LOWER(Keyword) LIKE '%credit%' THEN 'Credit Services'
        WHEN LOWER(Keyword) LIKE '%debt%' THEN 'Generic Debt'
        WHEN Keyword IS NULL OR Keyword = '' THEN 'No Keyword (Direct/Display)'
        ELSE 'Other Specific Terms'
    END AS Keyword_Cluster,
    COUNT(*) AS Total_Leads,
    SUM(CASE WHEN CallStatus = 'Closed' THEN 1 ELSE 0 END) AS Closed_Sales,
    ROUND(100.0 * SUM(CASE WHEN CallStatus = 'Closed' THEN 1 ELSE 0 END) / COUNT(*), 2) AS Close_Rate_Pct
FROM leadanalysisdata
GROUP BY 1
ORDER BY Close_Rate_Pct DESC;

SELECT DISTINCT LOWER(SearchQuery),
    COUNT(*) AS Total_Leads,
    SUM(CASE WHEN CallStatus = 'Closed' THEN 1 ELSE 0 END) AS Closed_Sales,
    ROUND(100.0 * SUM(CASE WHEN CallStatus = 'Closed' THEN 1 ELSE 0 END) / COUNT(*), 2) AS Close_Rate_Pct
FROM leadanalysisdata
GROUP BY 1
ORDER BY Close_Rate_Pct DESC;

-- This query identifies which Keywords are "leaking" money by triggering the wrong Search Queries.
SELECT 
    Keyword,
    SearchQuery,
    COUNT(*) AS Lead_Volume,
    SUM(CASE WHEN CallStatus = 'Closed' THEN 1 ELSE 0 END) AS Closed_Sales,
    ROUND(100.0 * SUM(CASE WHEN CallStatus = 'Closed' THEN 1 ELSE 0 END) / COUNT(*), 2) AS Close_Rate
FROM leadanalysisdata
WHERE 
    -- Filter out NULLS
    Keyword IS NOT NULL AND SearchQuery IS NOT NULL 
    -- Filter out empty strings/blanks
    AND Keyword != '' AND SearchQuery != '' 
    -- Look specifically for the "Gap"
    AND LOWER(Keyword) != LOWER(SearchQuery) 
GROUP BY Keyword, SearchQuery
HAVING COUNT(*) > 2
ORDER BY Lead_Volume DESC;

-- This query looks for high-performing Search Queries that you are not currently bidding on as exact keywords.
SELECT 
    SearchQuery,
    COUNT(*) AS Total_Leads,
    SUM(CASE WHEN CallStatus = 'Closed' THEN 1 ELSE 0 END) AS Closed_Sales,
    ROUND(100.0 * SUM(CASE WHEN CallStatus = 'Closed' THEN 1 ELSE 0 END) / COUNT(*), 2) AS Close_Rate
FROM leadanalysisdata
WHERE LOWER(SearchQuery) NOT IN (SELECT DISTINCT LOWER(Keyword) FROM leadanalysisdata WHERE Keyword IS NOT NULL)
GROUP BY SearchQuery
HAVING COUNT(*) > 5
ORDER BY Close_Rate DESC;

select distinct LandingPageURL from leadanalysisdata
CREATE DATABASE Customer_Behavior
 
USE Customer_Behavior

SELECT * FROM [dbo].[FMCG_Customer_Pulse_Modified]

--Total customers
SELECT COUNT(*) FROM [dbo].[FMCG_Customer_Pulse_Modified]

--Duplicate row
SELECT USER_ID , COUNT(*) AS CNT
FROM [dbo].[FMCG_Customer_Pulse_Modified]
GROUP BY USER_ID
HAVING COUNT(*)>1  --(No duplicates)

-- 1. Identify high-value customer segments
SELECT Age_group,[Income_Segment],[Spend_Segment],count(*) as Customer_count,
ROUND(AVG([Monthly_Spend]),2) AS Avg_Monthly_Spend,ROUND(AVG([Loyalty_Score]),2) AS Avg_Loyalty_Group
FROM [dbo].[FMCG_Customer_Pulse_Modified]
GROUP BY Age_group,[Income_Segment],[Spend_Segment]
HAVING COUNT(*)>=100
ORDER BY Avg_Monthly_Spend desc, Avg_Loyalty_Group desc

--2. Find customers at risk of switching
SELECT DISTINCT [Price_Hike_Reaction] FROM [dbo].[FMCG_Customer_Pulse_Modified]
------------
SELECT Age_group, Income_Segment,count(*) as total_customers,
sum(
  CASE WHEN [Price_Hike_Reaction]='Switch to a cheaper brand'
  THEN 1 ELSE 0
  END) AS Customer_at_risk,
  ROUND(100.0*
  sum(
  CASE WHEN [Price_Hike_Reaction]='Switch to a cheaper brand'
  THEN 1 ELSE 0
  END)/COUNT(*),2)AS percentage_of_cust_at_risk
  FROM [dbo].[FMCG_Customer_Pulse_Modified]
  GROUP BY Age_group, Income_Segment
  ORDER BY percentage_of_cust_at_risk DESC
  -- ALL AGE GROUP WITH LOW INCOME_SEGMENT ARE MOSTLY VULNERABLE TO SWITCHING BRANDS
  ----------
  SELECT count(*) as total_cust
  FROM [dbo].[FMCG_Customer_Pulse_Modified]
  WHERE Age_group='18-25' AND Income_Segment='Low' AND [Price_Hike_Reaction]='Switch to a cheaper brand'


  --3. Find the most valuable "loyal + high spend" segments
  SELECT AVG(Monthly_Spend)
         FROM [dbo].[FMCG_Customer_Pulse_Modified]
 -----------------
 SELECT AVG(Loyalty_Score)
         FROM [dbo].[FMCG_Customer_Pulse_Modified]
-------------------
  SELECT
    Age_Group,
    Income_Segment,
    Spend_Segment,
    COUNT(*) AS Customers,
    AVG(Monthly_Spend) AS Avg_Spend,
    AVG(Loyalty_Score) AS Avg_Loyalty
FROM [dbo].[FMCG_Customer_Pulse_Modified]
GROUP BY
    Age_Group,
    Income_Segment,
    Spend_Segment
HAVING
    COUNT(*) >= 100
    AND AVG(Monthly_Spend) >
        (SELECT AVG(Monthly_Spend)
         FROM [dbo].[FMCG_Customer_Pulse_Modified])
    AND AVG(Loyalty_Score) >
        (SELECT AVG(Loyalty_Score)
         FROM [dbo].[FMCG_Customer_Pulse_Modified])
ORDER BY Avg_Spend DESC;


--4. Find loyal customers who are still price-sensitive
SELECT
    Age_Group,
    Income_Segment,
    COUNT(*) AS Customers,
    AVG(Loyalty_Score) AS Avg_Loyalty,
    SUM(
        CASE
            WHEN Price_Hike_Reaction = 'Switch to a cheaper brand'
            THEN 1 ELSE 0
        END
    ) AS Likely_To_Switch
FROM [dbo].[FMCG_Customer_Pulse_Modified]
GROUP BY
    Age_Group,
    Income_Segment
HAVING AVG(Loyalty_Score) >=
       (SELECT AVG(Loyalty_Score)
        FROM [dbo].[FMCG_Customer_Pulse_Modified])
ORDER BY Likely_To_Switch DESC


--5. Identify customers who need retention strategies
WITH Customer_Segments AS (
    SELECT
        Age_Group,
        Income_Segment,
        Spend_Segment,
        COUNT(*) AS Customers,
        AVG(Loyalty_Score) AS Avg_Loyalty,
        AVG(CAST(Monthly_Spend AS FLOAT)) AS Avg_Spend,

        CASE
            WHEN AVG(Loyalty_Score) < 0.30
                 AND AVG(CAST(Monthly_Spend AS FLOAT)) > 5000
            THEN 'High Priority Retention'

            WHEN AVG(Loyalty_Score) < 0.30
            THEN 'Retention Required'

            WHEN AVG(Loyalty_Score) >= 0.60
                 AND AVG(CAST(Monthly_Spend AS FLOAT)) > 5000
            THEN 'High Value Loyal'

            ELSE 'Stable'
        END AS Customer_Segment

    FROM [dbo].[FMCG_Customer_Pulse_Modified]

    GROUP BY
        Age_Group,
        Income_Segment,
        Spend_Segment
)

SELECT *
FROM Customer_Segments
WHERE Customer_Segment = 'High Priority Retention'

--6. Determine where price increases could hurt the business most
SELECT
    Income_Segment,
    COUNT(*) AS Total_Customers,
    SUM(
        CASE
            WHEN Price_Hike_Reaction = 'Switch to a cheaper brand'
            THEN 1 ELSE 0
        END
    ) AS Switching_Customers,

    AVG(Monthly_Spend) AS Avg_Spend,

    ROUND(
        100.0 *
        SUM(
            CASE
                WHEN Price_Hike_Reaction = 'Switch to a cheaper brand'
                THEN 1 ELSE 0
            END
        ) / COUNT(*),
        2
    ) AS Switching_Rate

FROM [dbo].[FMCG_Customer_Pulse_Modified]
GROUP BY Income_Segment
ORDER BY Switching_Rate DESC


SELECT  Income_Segment,Price_Hike_Reaction
FROM [dbo].[FMCG_Customer_Pulse_Modified]
WHERE Income_Segment='Medium'AND Price_Hike_Reaction='Switch to a cheaper brand'

SELECT * FROM [dbo].[FMCG_Customer_Pulse_Modified]
WHERE Price_Hike_Reaction='Switch to a cheaper brand'

--7. Find the best channel for customer retention
SELECT
    Preferred_Channel,
    COUNT(*) AS Customers,

    AVG(Loyalty_Score) AS Avg_Loyalty,

    ROUND(
        100.0 *
        SUM(
            CASE
                WHEN Price_Hike_Reaction = 'Switch to a cheaper brand'
                THEN 1 ELSE 0
            END
        ) / COUNT(*),
        2
    ) AS Switching_Rate

FROM [dbo].[FMCG_Customer_Pulse_Modified]
GROUP BY Preferred_Channel
ORDER BY Avg_Loyalty DESC

--8. Find the best combination of channel and customer segment
SELECT
    Preferred_Channel,
    Income_Segment,
    Spend_Segment,
    COUNT(*) AS Customers,
    AVG(Loyalty_Score) AS Avg_Loyalty,
    AVG(Monthly_Spend) AS Avg_Spend
FROM [dbo].[FMCG_Customer_Pulse_Modified]
GROUP BY
    Preferred_Channel,
    Income_Segment,
    Spend_Segment
HAVING COUNT(*) >= 100
ORDER BY
    Avg_Loyalty DESC,
    Avg_Spend DESC
--CUSTOMERS WITH HIGH LOYAL AND HIGHLY SPENDING ARE MOSTLY PREFERRED Discount Wholesalers

--9. Find the strongest customer influence for high-value customers
SELECT
    Primary_Influence,
    COUNT(*) AS Customers,
    AVG(Monthly_Spend) AS Avg_Spend,
    AVG(Loyalty_Score) AS Avg_Loyalty
FROM [dbo].[FMCG_Customer_Pulse_Modified]
GROUP BY Primary_Influence
HAVING COUNT(*) >= 100
ORDER BY Avg_Spend DESC

-- 10. Identify the most price-sensitive customer segments

SELECT
    Price_Importance_Rating,
    Age_Group,
    COUNT(*) AS Customers,

    SUM(
        CASE
            WHEN Price_Hike_Reaction = 'Switch to a cheaper brand'
            THEN 1 ELSE 0
        END
    ) AS Switching_Customers,

    ROUND(
        100.0 *
        SUM(
            CASE
                WHEN Price_Hike_Reaction = 'Switch to a cheaper brand'
                THEN 1 ELSE 0
            END
        ) / COUNT(*),
        2
    ) AS Switching_Rate

FROM [dbo].[FMCG_Customer_Pulse_Modified]
GROUP BY
    Price_Importance_Rating,
    Age_Group
HAVING COUNT(*) >= 100
ORDER BY Switching_Rate DESC

SELECT count(*) as total_cust
FROM [dbo].[FMCG_Customer_Pulse_Modified]
WHERE Price_Hike_Reaction = 'Switch to a cheaper brand'AND [Price_Importance_Rating]=4 AND
[Age_group]='56+'

SELECT count(*) as total_cust
FROM [dbo].[FMCG_Customer_Pulse_Modified]
WHERE [Price_Importance_Rating]=4 AND
[Age_group]='56+'

--11. Create a customer opportunity ranking
WITH segment_analysis AS
(
    SELECT
        Age_Group,
        Income_Segment,
        Spend_Segment,
        COUNT(*) AS Customers,
        AVG(Monthly_Spend) AS Avg_Spend,
        AVG(Loyalty_Score) AS Avg_Loyalty
    FROM [dbo].[FMCG_Customer_Pulse_Modified]
    GROUP BY
        Age_Group,
        Income_Segment,
        Spend_Segment
    HAVING COUNT(*) >= 100
)

SELECT
    *,
    RANK() OVER (
        ORDER BY
            Avg_Spend DESC,
            Avg_Loyalty DESC
    ) AS Opportunity_Rank
FROM segment_analysis
ORDER BY Opportunity_Rank

-- 12. Find "loyalty gaps"
SELECT
    Price_Hike_Reaction,
    COUNT(*) AS Customers,
    AVG(Loyalty_Score) AS Avg_Loyalty,
    AVG(Monthly_Spend) AS Avg_Spend
FROM [dbo].[FMCG_Customer_Pulse_Modified]
GROUP BY Price_Hike_Reaction
ORDER BY Avg_Loyalty DESC;

--13. Create a management-level summary table
SELECT
    Income_Segment,
    Age_Group,

    COUNT(*) AS Customers,

    ROUND(AVG(Monthly_Income), 2) AS Avg_Income,

    ROUND(AVG(Monthly_Spend), 2) AS Avg_Spend,

    ROUND(AVG(Loyalty_Score), 2) AS Avg_Loyalty,

    ROUND(
        100.0 *
        SUM(
            CASE
                WHEN Price_Hike_Reaction = 'Switch to a cheaper brand'
                THEN 1 ELSE 0
            END
        ) / COUNT(*),
        2
    ) AS Switching_Rate

FROM [dbo].[FMCG_Customer_Pulse_Modified]
GROUP BY
    Income_Segment,
    Age_Group
ORDER BY
    Income_Segment,
    Age_Group;
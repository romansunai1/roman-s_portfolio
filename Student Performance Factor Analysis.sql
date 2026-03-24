UPDATE StudentPerformanceFactors
SET
Teacher_Quality= COALESCE(Teacher_Quality, 'Unknown'),
Parental_Education_Level= COALESCE(Parental_Education_Level, 'Unknown'),
Distance_from_Home= COALESCE(Distance_from_Home, 'Unknown') 
WHERE Teacher_Quality IS NULL OR Parental_Education_Level IS NULL OR Distance_from_Home IS NULL
-- Replaced NULL values in these three columns with 'Unknown' to ensure data consistency.

-- 1. Find total number of students, average exam score and maximum and minimum exam score.
SELECT COUNT(*) AS total_number_of_students,
ROUND(AVG(CAST(Exam_Score AS FLOAT)),2) AS avg_exam_score,
MAX(Exam_Score) AS max_exam_score,
MIN(Exam_Score) AS min_exam_score
FROM StudentPerformanceFactors
-- One student has exam score 101 which I think is a mistake so I deleted this one row.
DELETE FROM StudentPerformanceFactors
WHERE Exam_Score = 101

-- 2. Analyze student performance across different school types by calculating the total student count and average exam score for each category.
SELECT School_Type,
COUNT(*) AS total_students,
ROUND(AVG(CAST(Exam_Score AS FLOAT)),2) AS avg_score
FROM StudentPerformanceFactors
GROUP BY School_Type
ORDER BY avg_score DESC
-- Findings: Data shows almost identical performance level between private and public schools. This indicates that school type is not a primary driver of academic success in this dataset, and other individual factors likely play a more significant role.

-- 3. Compare individual student scores against the overall average, categorize students into 'Above Average' or 'Below Average' groups and calculate the performance gap for each student.
SELECT Hours_Studied,
	   Attendance,
       Exam_Score,
ROUND(AVG(CAST(Exam_Score AS FLOAT)) OVER(),2) AS overall_avg,
ROUND((Exam_Score - ROUND(AVG(CAST(Exam_Score AS FLOAT)) OVER(),2)),2) AS Performance_gap,
CASE 
WHEN Exam_Score < AVG(CAST(Exam_Score AS FLOAT)) OVER() THEN 'Below Average'
WHEN Exam_Score > AVG(CAST(Exam_Score AS FLOAT)) OVER() THEN 'Above Average' END AS Performance_status
FROM StudentPerformanceFactors
-- Findings: By calculating the individual performance gap against the global average, we identified the exact distance each student needs to bridge. This allows for personalized interventions, focusing on students with the largest negative gaps regardless of their study hours.

-- 4. Identify high-efficiency students by comparing individual study hours and exam scores against global averages. Filter for students who achieve above-average scores despite studying fewer hours than the average student.
WITH GlobalMetrics AS(
SELECT Hours_Studied,
	   Exam_Score,
ROUND(AVG(CAST(Exam_Score AS FLOAT)) OVER(),2) AS avg_exam_score,
ROUND(AVG(CAST(Hours_Studied AS FLOAT)) OVER(),2) AS avg_hours_studied
FROM StudentPerformanceFactors)

SELECT *
FROM GlobalMetrics
WHERE Exam_Score > avg_exam_score AND Hours_Studied < avg_hours_studied
ORDER BY Exam_Score DESC
-- Findings: These results prove that study time alone does not guarantee success. The existence of students scoring 90-100 with below-average study hours suggests that other factors could be more decisive for their academic performance.

-- 5. Investigate the relationship between internet access, sleep duration, and exam performance. Calculate the average score for students with and without internet, and identify which sleep category yields the highest average results.
SELECT Internet_Access,
	   Sleep_Hours,
	   COUNT(*) AS total_students,
	   ROUND(AVG(CAST(Exam_Score AS FLOAT)),2) AS avg_exam_score
FROM StudentPerformanceFactors
GROUP BY Internet_Access, Sleep_Hours
ORDER BY avg_exam_score DESC
-- Findings: Our analysis reveals that internet access is stronger predictor of academic success than sleep duration. Students with internet access has performed better in exam than students without internet access. Interesting finding is that students with internet access who slept only 4 hours have the highest average exam score.

-- 6. Analyze the impact of attendance on student performance by categorizing students into 'Low', 'Medium', and 'High' attendance groups.
SELECT CASE
WHEN Attendance <70 THEN 'Low'
WHEN Attendance BETWEEN 70 AND 90 THEN 'Medium' ELSE 'High' END AS Attendance_category,
COUNT(*) AS total_students,
ROUND(AVG(CAST(Exam_Score AS FLOAT)),2) AS avg_exam_score
FROM StudentPerformanceFactors
GROUP BY CASE
WHEN Attendance <70 THEN 'Low'
WHEN Attendance BETWEEN 70 AND 90 THEN 'Medium' ELSE 'High' END
ORDER BY avg_exam_score DESC
-- Findings: From the results we can see positive correlation between attendance and average score. In general students who have higher attendance rate are more likely to perform better in exams.

-- 7. Retrieve all students whose exam score matches the overall school average.
SELECT Hours_Studied,
	   Exam_Score
FROM StudentPerformanceFactors
WHERE Exam_Score = (SELECT ROUND(AVG(CAST(Exam_Score AS FLOAT)),0) FROM StudentPerformanceFactors)
-- Findings: Reaching average exam score is achieved through vastly different efforts. Some students required over 20 hours of study to hit this mark, while others achieved it in fewer than 10 hours.

-- 8. Analyze student progress by calculating the performance gap between current exam scores and previous scores.
SELECT School_Type,
	   Motivation_Level,
	   ROUND(AVG(CAST(Exam_Score-Previous_Scores AS FLOAT)),2) AS gap
FROM StudentPerformanceFactors
GROUP BY School_Type, Motivation_Level
ORDER BY gap DESC
-- Findings: All student groups showed a consistent performance decline, with average scores dropping by 6 to almost 9 points. Despite this, highly motivated students in private schools seems to be the most resilient against this downward trend.

-- 9. Identify underperforming groups by School and Parental Education with an average score < 70, filtering only for segments with more than 100 students to ensure data reliability.
SELECT School_Type,
       Parental_Education_Level,
	   ROUND(AVG(CAST(Exam_Score AS FLOAT)),2) AS avg_exam_score,
	   COUNT(*) AS students_count
FROM StudentPerformanceFactors
GROUP BY School_Type, Parental_Education_Level
HAVING COUNT(*) > '100' AND ROUND(AVG(CAST(Exam_Score AS FLOAT)),2) < '70'
ORDER BY avg_exam_score DESC
-- Findings: Data shows that large student groups consistently average between 66 and 68 points regardless of parental education. This suggests that in this dataset, a parent's postgraduate degree does not guarantee significantly higher exam results than a high school background.

-- 10. Filter for the top 50 high-performing students who meet all ideal conditions: internet access, high motivation, above-average study hours, and excellent attendance.
SELECT TOP 50 
       Internet_Access,
	   Motivation_Level,
	   Hours_Studied,
	   Exam_Score
FROM StudentPerformanceFactors
WHERE Internet_Access = 'Yes' AND Motivation_Level = 'High' AND Attendance >= 95 AND Hours_Studied > (SELECT AVG(CAST(Hours_Studied AS FLOAT)) FROM StudentPerformanceFactors)
ORDER BY Exam_Score DESC
-- Findings: This group of students outperforms the overall average of 67 points, with top scores reaching 98 points. This confirms that while individual outliers exist, the combination of high motivation, attendance, and resources creates the most reliable environment for academic excellence.

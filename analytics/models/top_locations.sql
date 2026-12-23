SELECT
    job_location,
    COUNT(*) AS Num_postings
FROM {{ref('job_postings')}}
GROUP BY job_location

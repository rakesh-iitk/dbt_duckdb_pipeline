SELECT
    job_location,
    COUNT(*) AS Num_postings
FROM {{ref('job_posting')}}
GROUP BY job_location

-- SQL Project ----------> Social Media Project ----------------

-- Table name -- users, photos, comments, likes, follows, tags, photo_tags, 
use ig_clone;
-- Q.1	Are there any tables with duplicate or missing null values? If so, how would you handle them?
-- Table name -- users, photos, comments, likes, follows, tags, photo_tags, 

SELECT 
    *
FROM
    users;
SELECT 
    id, COUNT(*) AS duplicate_value
FROM
    users
GROUP BY id
HAVING COUNT(*) > 1;


describe tags;
SELECT 
    *
FROM
    tags;
SELECT 
    id, COUNT(*) AS duplicate_value
FROM
    tags
GROUP BY id
HAVING COUNT(*) > 1;


describe photos;
SELECT 
    *
FROM
    photos;
SELECT 
    id, COUNT(*) AS duplicate_value
FROM
    photos
GROUP BY id
HAVING COUNT(*) > 1;


-- Identifying Null Values

SELECT 
    *
FROM
    users
WHERE
    id IS NULL OR username IS NULL
        OR created_at IS NULL;

-- Handling Null Values

DELETE FROM users 
WHERE
    id IS NULL OR username IS NULL
    OR created_at IS NULL;

-- OR

UPDATE users 
SET 
    id = 'default_value'
WHERE
    id IS NULL;



-- 2.	What is the distribution of user activity levels (e.g., number of posts, likes, comments) across the user base?
-- Table name -- users, photos, comments, likes, follows, tags, photo_tags, 

SELECT 
    *
FROM
    users;
SELECT 
    u.id,
    u.username,
    COUNT(DISTINCT p.id) AS number_of_post,
    COUNT(DISTINCT l.photo_id) AS number_of_likes,
    COUNT(DISTINCT c.id) AS number_of_comment
FROM
    users AS u
        LEFT JOIN
    photos AS p ON u.id = p.user_id
        LEFT JOIN
    likes AS l ON u.id = l.user_id
        LEFT JOIN
    comments AS c ON u.id = c.user_id
GROUP BY u.id , u.username;


-- 3.	Calculate the average number of tags per post (photo_tags and photos tables).
-- Table name -- users, photos, comments, likes, follows, tags, photo_tags, 

with count_tag as(
	select p.id, count(pt.tag_id) as count_of_tag
    from photos as p
   left join photo_tags as pt on
    p.id = pt.tag_id
    group by p.id
)
select round(avg(count_of_tag),0) as avg_tag_per_post
from count_tag;


-- 4.	Identify the top users with the highest engagement rates (likes, comments) on their posts and rank them.
-- Table name -- users, photos, comments, likes, follows, tags, photo_tags, 

WITH likes_per_user AS (
    SELECT
        u.id, u.username,
        COUNT(l.photo_id) AS total_likes
    FROM users u
    LEFT JOIN photos p
        ON u.id = p.user_id
    LEFT JOIN likes l
        ON p.id = l.photo_id
    GROUP BY u.id, u.username
),
comments_per_user AS (
    SELECT
        u.id, u.username,
        COUNT(c.id) AS total_comments
    FROM users u
    LEFT JOIN photos p
        ON u.id = p.user_id
    LEFT JOIN comments c
        ON p.id = c.photo_id
    GROUP BY u.id, u.username
)
SELECT
    l.username, l.total_likes, c.total_comments,
    (l.total_likes + c.total_comments) AS engagement,
    RANK() OVER (
        ORDER BY (l.total_likes + c.total_comments) DESC
    ) AS engagement_rank
FROM likes_per_user l
JOIN comments_per_user c
    ON l.id = c.id
ORDER BY engagement DESC;


-- 5.	Which users have the highest number of followers and followings?
-- Table name -- users, photos, comments, likes, follows, tags, photo_tags

WITH followercount AS (
    SELECT
        follower_id,
        COUNT(followee_id) AS followings_count
    FROM follows
    GROUP BY follower_id
),
followingcount AS (
    SELECT
        followee_id,
        COUNT(follower_id) AS followers_count
    FROM follows
    GROUP BY followee_id
)
SELECT
    u.username,
    COALESCE(fce.followers_count, 0) AS followers,
    COALESCE(fc.followings_count, 0) AS followings
FROM users u
LEFT JOIN followercount fc
    ON u.id = fc.follower_id
LEFT JOIN followingcount fce
    ON u.id = fce.followee_id
ORDER BY followers DESC, followings DESC;


WITH follower_counts AS (
    SELECT
        followee_id AS user_id,
        COUNT(*) AS followers
    FROM follows
    GROUP BY followee_id
),
following_counts AS (
    SELECT
        follower_id AS user_id,
        COUNT(*) AS followings
    FROM follows
    GROUP BY follower_id
)
SELECT
    u.username,
    COALESCE(fc.followers, 0) AS followers,
    COALESCE(fg.followings, 0) AS followings
FROM users u
LEFT JOIN follower_counts fc ON u.id = fc.user_id
LEFT JOIN following_counts fg ON u.id = fg.user_id
WHERE COALESCE(fc.followers, 0) = (SELECT MAX(followers) FROM follower_counts)
   OR COALESCE(fg.followings, 0) = (SELECT MAX(followings) FROM following_counts);
   

-- 6.	Calculate the average engagement rate (likes, comments) per post for each user
-- Table name -- users, photos, comments, likes, follows, tags, photo_tags

WITH photo_counts AS (
    SELECT
        user_id,
        COUNT(*) AS total_posts
    FROM photos
    GROUP BY user_id
),
like_counts AS (
    SELECT
        p.user_id,
        COUNT(l.photo_id) AS total_likes
    FROM photos p
    LEFT JOIN likes l
        ON p.id = l.photo_id
    GROUP BY p.user_id
),
comment_counts AS (
    SELECT
        p.user_id,
        COUNT(c.id) AS total_comments
    FROM photos p
    LEFT JOIN comments c
        ON p.id = c.photo_id
    GROUP BY p.user_id
)
SELECT
    u.username,
    pc.total_posts,
    COALESCE(lc.total_likes, 0) AS total_likes,
    COALESCE(cc.total_comments, 0) AS total_comments,
    ROUND(
        (COALESCE(lc.total_likes, 0) + COALESCE(cc.total_comments, 0)) 
        / pc.total_posts,
        2
    ) AS avg_engagement_per_post
FROM users u
JOIN photo_counts pc
    ON u.id = pc.user_id
LEFT JOIN like_counts lc
    ON u.id = lc.user_id
LEFT JOIN comment_counts cc
    ON u.id = cc.user_id
ORDER BY avg_engagement_per_post DESC;

-- 7.	Get the list of users who have never liked any post (users and likes tables)
-- Table name -- users, photos, comments, likes, follows, tags, photo_tags

SELECT 
    id, username
FROM
    users
WHERE
    id NOT IN (SELECT 
            user_id
        FROM
            likes);
            
-- 8.	How can you leverage user-generated content (posts, hashtags, photo tags) to create more personalized and engaging ad campaigns?
-- Table name -- users, photos, comments, likes, follows, tags, photo_tags

SELECT 
    id AS tag_id, tag_name, COUNT(photo_id) AS tag_usage_count
FROM
    tags AS t
        JOIN
    photo_tags AS pt ON t.id = pt.tag_id
GROUP BY id , tag_name
ORDER BY tag_usage_count DESC;


/*9.	Are there any correlations between user activity levels and specific content types 
(e.g., photos, videos, reels)? How can this information guide content creation and curation strategies? */


SELECT 
    t.tag_name,
    COUNT(DISTINCT p.id) AS total_posts,
    COUNT(DISTINCT l.user_id) AS total_likes,
    COUNT(c.id) AS total_comments,
    (COUNT(DISTINCT l.user_id) + COUNT(c.id)) AS total_engagement,
    ROUND((COUNT(DISTINCT l.user_id) + COUNT(c.id)) / COUNT(DISTINCT p.id),
            2) AS avg_engagement_per_post
FROM
    tags AS t
        JOIN
    photo_tags AS pt ON t.id = pt.tag_id
        JOIN
    photos AS p ON pt.photo_id = p.id
        LEFT JOIN
    likes AS l ON p.id = l.photo_id
        LEFT JOIN
    comments AS c ON p.id = c.photo_id
GROUP BY t.tag_name
ORDER BY avg_engagement_per_post DESC;


-- 10.	Calculate the total number of likes, comments, and photo tags for each user
-- Table name -- users, photos, comments, likes, follows, tags, photo_tags

SELECT 
    u.id,
    u.username,
    COUNT(DISTINCT l.user_id, l.photo_id) AS total_likes,
    COUNT(DISTINCT c.id) AS total_comments,
    COUNT(DISTINCT pt.photo_id, pt.tag_id) AS total_photo_tags
FROM
    users u
        LEFT JOIN
    photos p ON u.id = p.user_id
        LEFT JOIN
    likes l ON p.id = l.photo_id
        LEFT JOIN
    comments c ON p.id = c.photo_id
        LEFT JOIN
    photo_tags pt ON p.id = pt.photo_id
GROUP BY u.id , u.username
ORDER BY total_photo_tags DESC;


-- Q. 11.	Rank users based on their total engagement (likes, comments, shares) over a month.
-- Table name -- users, photos, comments, likes, follows, tags, photo_tags


WITH likes_m AS (
    SELECT p.user_id, COUNT(*) AS total_likes
    FROM photos p
    JOIN likes l 
        ON p.id = l.photo_id
	-- got date from min(created_at) and last date max(created_at) from users then used date
    WHERE l.created_at >= '2017-01-01'
      AND l.created_at <  '2017-02-01'
    GROUP BY p.user_id
),
comments_m AS (
    SELECT p.user_id, COUNT(*) AS total_comments
    FROM photos p
    JOIN comments c 
        ON p.id = c.photo_id
    WHERE c.created_at >= '2017-01-01'
      AND c.created_at <  '2017-02-01'
    GROUP BY p.user_id
)

SELECT
    u.id,
    u.username,
    COALESCE(l.total_likes,0) AS total_likes,
    COALESCE(c.total_comments,0) AS total_comments,
    COALESCE(l.total_likes,0) + COALESCE(c.total_comments,0) AS total_engagement,
    DENSE_RANK() OVER (
        ORDER BY (COALESCE(l.total_likes,0) + COALESCE(c.total_comments,0)) DESC
    ) AS engagement_rank
FROM users u
LEFT JOIN likes_m l ON u.id = l.user_id
LEFT JOIN comments_m c ON u.id = c.user_id
ORDER BY engagement_rank;


/* 12.	Retrieve the hashtags that have been used in posts with the highest average number of likes. 
Use a CTE to calculate the average likes for each hashtag first */
-- Table name -- users, photos, comments, likes, follows, tags, photo_tags

WITH likes_per_post AS (
    SELECT 
        p.id,
        COUNT(l.user_id) AS total_likes
    FROM photos p
    LEFT JOIN likes l ON p.id = l.photo_id
    GROUP BY p.id
),
hashtag_avg AS (
    SELECT
        t.tag_name,
        AVG(lp.total_likes) AS avg_likes
    FROM tags t
    JOIN photo_tags pt ON t.id = pt.tag_id
    JOIN likes_per_post lp ON pt.photo_id = lp.id
    GROUP BY t.tag_name
)

SELECT *
FROM hashtag_avg
WHERE avg_likes = (
    SELECT MAX(avg_likes)
    FROM hashtag_avg
);


-- 13.	Retrieve the users who have started following someone after being followed by that person
-- Table name -- users, photos, comments, likes, follows, tags, photo_tags

SELECT 
    f1.follower_id AS Followed_User,
    f1.followee_id AS Follower_User
FROM
    follows AS f1
        JOIN
    follows AS f2 ON f1.follower_id = f2.followee_id
        AND f1.followee_id = f2.follower_id
        AND f1.created_at > f2.created_at;
    
    

-- Subjective Questions Query 
/* 1. Based on user engagement and activity levels, which users would you consider the most loyal or valuable? 
How would you reward or incentivize these users? */

WITH photo_counts AS (
    SELECT
        user_id,
        COUNT(*) AS total_posts
    FROM photos
    GROUP BY user_id
),
like_counts AS (
    SELECT
        p.user_id,
        COUNT(l.photo_id) AS total_likes
    FROM photos p
    LEFT JOIN likes l
        ON p.id = l.photo_id
    GROUP BY p.user_id
),
comment_counts AS (
    SELECT
        p.user_id,
        COUNT(c.id) AS total_comments
    FROM photos p
    LEFT JOIN comments c
        ON p.id = c.photo_id
    GROUP BY p.user_id
),
follower_count as(
    SELECT followee_id AS user_id, COUNT(*) AS total_followers
    FROM follows
    GROUP BY followee_id )
select u.id, u.username,
coalesce(pc.total_posts, 0) as num_of_posts,
coalesce(lc.total_likes, 0) as num_of_likes,
coalesce(cc.total_comments, 0) as num_of_comments,
coalesce(fc.total_followers, 0) as num_followers,
(coalesce(pc.total_posts, 0) + coalesce(lc.total_likes, 0) + coalesce(cc.total_comments, 0) + coalesce(fc.total_followers, 0)) as engagement_rate
from users as u
left join photo_counts as pc on u.id =pc.user_id
left join like_counts as lc on u.id = lc.user_id
left join comment_counts as cc on u.id = cc.user_id
left join follower_count as fc on u.id = fc.user_id
order by engagement_rate desc;


/* 2. For inactive users, what strategies would you recommend to re-engage them and encourage them to start 
posting or engaging again? */

With Post_activity as(
	select user_id, count(*) as total_posts
    from photos 
    group by user_id
),
like_activity as (
	select user_id, count(*) as total_likes
    from likes
    group by user_id
),
comment_activity as (
	select user_id,
    count(*) as total_comments
    from comments
    group by user_id
),
follow_activity as(
	select follower_id, count(*) as total_following
    from follows
    group by follower_id
)
select
	u.id, u.username,
    coalesce(pa.total_posts, 0) as num_of_posts,
    coalesce(la.total_likes, 0) as num_of_likes,
    coalesce(ca.total_comments, 0) as num_of_comments,
    coalesce(fa.total_following, 0) as num_of_following,
    (coalesce(pa.total_posts,0) + coalesce(la.total_likes, 0) + coalesce(ca.total_comments, 0) + coalesce(fa.total_following, 0)) as engagement_rnk
    from users as u
    left join post_activity as pa on u.id = pa.user_id
    left join like_activity as la on u.id = la.user_id
    left join comment_activity as ca on u.id = ca.user_id
    left join follow_activity as fa on u.id = fa.follower_id
    order by engagement_rnk asc;
    


/* 3. Which hashtags or content topics have the highest engagement rates? How can this information 
guide content strategy and ad campaigns? */


WITH hashtag_engagement AS (
    SELECT
        t.tag_name,
        COUNT(DISTINCT p.id) AS total_posts,
        COUNT(DISTINCT l.user_id) AS total_likes,
        COUNT(c.id) AS total_comments,
        (COUNT(DISTINCT l.user_id) + COUNT(c.id)) AS total_engagement
    FROM tags t
    JOIN photo_tags pt
        ON t.id = pt.tag_id
    JOIN photos p
        ON pt.photo_id = p.id
    LEFT JOIN likes l
        ON p.id = l.photo_id
    LEFT JOIN comments c
        ON p.id = c.photo_id
    GROUP BY t.tag_name
)
SELECT
    tag_name,
    total_posts,
    total_likes,
    total_comments,
    total_engagement,
    ROUND(total_engagement / total_posts, 2) AS engagement_rate
FROM hashtag_engagement
ORDER BY engagement_rate DESC;

/* 4. Are there any patterns or trends in user engagement based on demographics 
(age, location, gender) or posting times? How can these insights inform targeted marketing campaigns? */

WITH post_engagement AS (
    SELECT
        p.id AS photo_id,
        HOUR(p.created_dat) AS posting_hour,
        COUNT(DISTINCT l.user_id) AS total_likes,
        COUNT(c.id) AS total_comments
    FROM photos p
    LEFT JOIN likes l
        ON p.id = l.photo_id
    LEFT JOIN comments c
        ON p.id = c.photo_id
    GROUP BY p.id, posting_hour
)

SELECT
    posting_hour,
    COUNT(photo_id) AS total_posts,
    SUM(total_likes) AS likes,
    SUM(total_comments) AS comments,
    ROUND((SUM(total_likes) + SUM(total_comments)) / COUNT(photo_id), 2) 
        AS avg_engagement
FROM post_engagement
GROUP BY posting_hour
ORDER BY avg_engagement DESC;

/* 5. Based on follower counts and engagement rates, which users would be ideal candidates for influencer
 marketing campaigns? How would you approach and collaborate with these influencers? */
 
 WITH Followers AS (
    SELECT f.follower_id AS user_id,
          COUNT(f.follower_id) AS follower_count
    FROM follows f
    GROUP BY f.follower_id),
total_likes_n_comments AS (
    SELECT p.user_id,
        COUNT(DISTINCT l.user_id) AS total_likes,
        COUNT(DISTINCT c.id) AS total_comments
    FROM photos p
    LEFT JOIN likes l ON p.id = l.photo_id
    LEFT JOIN comments c ON p.id = c.photo_id
    GROUP BY p.user_id),
Final AS (
    SELECT u.id, u.username as Username,
	coalesce(sum(f.follower_count),0) as Follower_count,
	coalesce(sum(t.total_likes),0) AS Total_likes,
	coalesce(sum(t.total_comments),0) AS Total_comments,
	Round(coalesce(sum(t.total_likes), 0) + coalesce(sum(t.total_comments),0) / coalesce(count(f.follower_count),1),0) 
	AS Engagement_rate
    FROM users u
    LEFT JOIN Followers f ON u.id = f.user_id
    LEFT JOIN total_likes_n_comments t ON u.id = t.user_id
    group by u.id ,u.username )
    
SELECT
    id AS User_id, Username, Follower_count, 
    Total_likes, Total_comments, Engagement_rate
FROM Final 
where Follower_count != 0
ORDER BY engagement_rate DESC, follower_count DESC
limit 10;
 
/* 6. Based on user behavior and engagement data, how would you segment the user base for 
targeted marketing campaigns or personalized recommendations? */

with Posts as (
select user_id, count(*) as total_post
from photos
group by user_id
),
likes as (
	select user_id, count(*) as total_likes
    from likes 
    group by user_id
),
comments as (
	select user_id, count(*) as total_comments
    from comments
    group by user_id
),

eng_segment as (select u.username, u.id,
coalesce(p.total_post, 0) as num_of_post,
coalesce(l.total_likes, 0) as num_of_likes,
coalesce(c.total_comments, 0) as num_of_comments,
	round(
	(coalesce(l.total_likes, 0) + coalesce(c.total_comments, 0)) / coalesce(p.total_post, 0), 2
		)AS engagement_rate
from users as u
    left join posts as p on u.id = p.user_id
    left join likes as l on u.id = l.user_id
    left join comments as c on u.id = c.user_id
    )
select *,
case
	when engagement_rate > 150 then "Active_Users"
    when engagement_rate between 100 and 150 then "Moderate_Users"
    Else "Inactive_Users" end as user_segment
from eng_segment
order by engagement_rate;


/* 7. If data on ad campaigns (impressions, clicks, conversions) is available, 
how would you measure their effectiveness and optimize future campaigns? */



/* 8. How can you use user activity data to identify potential brand ambassadors 
or advocates who could help promote Instagram's initiatives or events? */



/* 9. How would you approach this problem, if the objective and subjective questions weren't given? */



/* 10. Assuming there's a "User_Interactions" table tracking user engagements, how can you update the 
"Engagement_Type" column to change all instances of "Like" to "Heart" to align with Instagram's terminology? */



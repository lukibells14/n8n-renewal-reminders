-- 1. Tables
CREATE TABLE extinguishers (
  id serial PRIMARY KEY,
  client_name text,
  email text,
  unit_type text,
  expiry_date date
);

CREATE TABLE reminder_log (
  id serial PRIMARY KEY,
  extinguisher_id integer REFERENCES extinguishers(id),
  days_before integer,            -- reminder stage: 30, 14 or 3
  sent_on date DEFAULT CURRENT_DATE
);

-- 2. Made-up test clients. Use your own test address for the emails
INSERT INTO extinguishers (client_name, email, unit_type, expiry_date) VALUES
('Pine Cafe',      'customer@example.com', 'ABC 10 lbs', CURRENT_DATE + 30),
('Session Hotel',  'customer@example.com', 'CO2 5 lbs',  CURRENT_DATE + 14),
('Burnham Bakery', 'customer@example.com', 'ABC 5 lbs',  CURRENT_DATE + 3),
('Camp Dental',    'customer@example.com', 'ABC 10 lbs', CURRENT_DATE + 90),
('Old Town Gym',   'customer@example.com', 'CO2 10 lbs', CURRENT_DATE - 5),
('Hilltop Store',  NULL,                   'ABC 5 lbs',  CURRENT_DATE + 14);

-- 3. Find expiring units: clients due a reminder they have not received yet
SELECT id, client_name, email, unit_type,
       to_char(expiry_date, 'Mon DD, YYYY') AS expires_on,
       days_left, stage
FROM (
  SELECT *, expiry_date - CURRENT_DATE AS days_left,
         CASE WHEN expiry_date - CURRENT_DATE <= 3 THEN 3
              WHEN expiry_date - CURRENT_DATE <= 14 THEN 14
              ELSE 30 END AS stage
  FROM extinguishers
) e
WHERE days_left BETWEEN 0 AND 30
  AND email IS NOT NULL
  AND NOT EXISTS (
    SELECT 1 FROM reminder_log l
    WHERE l.extinguisher_id = e.id
      AND l.days_before = e.stage
      AND l.sent_on >= e.expiry_date - 30
  );

-- 4. Find clients to call: expired units, or expiring soon with no email
SELECT COUNT(*) AS total,
       string_agg(client_name || ' - expires ' || to_char(expiry_date, 'Mon DD, YYYY'), E'\n') AS client_list
FROM extinguishers
WHERE expiry_date < CURRENT_DATE
   OR (email IS NULL AND expiry_date - CURRENT_DATE <= 30)
HAVING COUNT(*) > 0;

-- 5. Test a missed day: after a first run, make one client a day late.
-- The next run should send 1 reminder (13 days left), and the run after it 0
DELETE FROM reminder_log WHERE extinguisher_id = 2;
UPDATE extinguishers SET expiry_date = CURRENT_DATE + 13 WHERE id = 2;

# Renewal Reminders

A scheduled n8n workflow for a fire safety business. Every morning it finds fire extinguishers that are about to expire, emails those clients, and sends the team a list of clients who need a phone call.

![Workflow](workflow.png)

## The problem

Extinguishers expire on different dates for every client. When someone has to remember each one, renewals get missed. This workflow checks every unit each day without anyone having to start it.

## How it works

The workflow runs daily at 8am, Manila time.

| Step | What it does |
|---|---|
| Find expiring units | Finds clients who are due a reminder and have not received it yet |
| Send reminder | Emails each client their unit type and expiry date |
| Log reminder | Records the reminder in PostgreSQL, so it is not sent twice |
| Find clients to call | Finds expired units, and units expiring within 30 days with no email on file |
| Send call list | Sends the team one summary email. Nothing is sent if the list is empty |

Each client gets up to three reminders, one per stage:

| Days left | Stage |
|---|---|
| 15 to 30 | 30 |
| 4 to 14 | 14 |
| 0 to 3 | 3 |

Stages cover a range of days, so if the workflow misses a day, the next run still sends the reminder.

## Problems found while building

| Problem | Cause | Fix |
|---|---|---|
| 8am reminders would have gone out at 9pm | The workflow was using New York time | Set the workflow timezone to Asia/Manila |
| A missed day meant a lost reminder | The query matched exactly 30, 14 or 3 days | Used stages that cover a range of days |
| A client could be emailed again on later runs | The log stored the stage, but the query compared it with the days left | Compared stage with stage |
| A client with no email was left off the team's call list | The query used `IS NOT NULL` instead of `IS NULL` | Corrected the condition and checked the expected count |

## Tests

| Test | Expected result |
|---|---|
| First run with the test clients | 3 reminders, and 2 clients on the call list |
| Run again on the same day | 0 reminders |
| One client is a day late (13 days left) | 1 reminder, logged as stage 14 |
| Run again after that | 0 reminders |

## Known limits

- n8n must be running at 8am. If it is off, reminders wait until the next daily run
- The call list repeats every day until the client's record is updated
- An email counts as sent once the mail server accepts it. Bounced emails are not tracked

## Run it yourself

1. Import `workflow.json` into n8n
2. Run sections 1 and 2 of `queries.sql` to create the tables and test clients
3. Add your own SMTP and PostgreSQL credentials
4. Replace `sender@example.com`, `team@example.com` and `customer@example.com` with your own addresses
5. Run the workflow twice. The second run should send no reminders
6. Run section 5 of `queries.sql`, then run the workflow twice more to test a missed day

## Built with

n8n (self-hosted in Docker), PostgreSQL, SMTP email

# TTRPG club scheduler

The project reads Telegram-style game requests from `requests/`, checks them
against the local MySQL database, and writes a JSON schedule for the following
Monday through Sunday.

The database model is documented in
[`docs/database-architecture.md`](docs/database-architecture.md).

## Prerequisites

The commands below assume macOS with Homebrew. Install Colima, the Docker CLI,
Docker Compose, and Python if they are not already installed:

```sh
brew install colima docker docker-compose python
```

Verify that the commands are available:

```sh
colima version
docker version
docker-compose version
python3 --version
```

This repository uses the standalone `docker-compose` command. If the Docker
Compose plugin is installed instead, the equivalent command is
`docker compose`.

## First-time setup

Run all commands from the repository root:

```sh
cd /path/to/ttrpg-club-scheduler
```

Start the Colima virtual machine and confirm that Docker can reach it:

```sh
colima start
docker context use colima
docker info
```

Copy the local configuration template:

```sh
cp .env.example .env
```

The defaults use port `3306` for the normal database and port `3307` for the
isolated test database. Change `.env` before starting the containers if either
port is already occupied.

Create a Python virtual environment and install the MySQL driver:

```sh
python3 -m venv .venv
source .venv/bin/activate
python -m pip install --upgrade pip
python -m pip install -r requirements.txt
```

The virtual environment must be activated again with
`source .venv/bin/activate` in each new terminal session.

## Start the seeded test database

Start only the test database:

```sh
docker-compose --profile test up -d mysql-test
```

The first run may take a few minutes while Docker downloads MySQL and loads
the schema and fixtures. Check its state:

```sh
docker-compose --profile test ps
```

Wait until `mysql-test` reports `healthy`. Its default connection details are:

```text
Host:     127.0.0.1
Port:     3307
Database: ttrpg_club_test
User:     ttrpg_test
Password: ttrpg_test
```

An optional command-line connection check is:

```sh
mysql -h 127.0.0.1 -P 3307 -u ttrpg_test -pttrpg_test ttrpg_club_test
```

The `mysql` client is not required by the Python scheduler.

## Build a schedule

With the virtual environment active and `mysql-test` healthy, build the
schedule for the week after today's date:

```sh
python scripts/build_schedule.py
```

The result is written to `schedule_next_week.json`.

The fixture requests use dates around July and August 2026. To reproduce the
included example week, run:

```sh
python scripts/build_schedule.py \
  --reference-date 2026-07-26 \
  --output schedule_next_week.json
```

That command schedules requests from Monday, July 27 through Sunday, August 2.
To exercise more of the August fixture requests, choose a reference date whose
following week contains them, for example:

```sh
python scripts/build_schedule.py \
  --reference-date 2026-08-02 \
  --output schedule_next_week.json
```

By default, room reservations already stored in MySQL are treated as occupied.
To test scheduling the request files without those existing reservations:

```sh
python scripts/build_schedule.py \
  --reference-date 2026-08-02 \
  --ignore-existing-bookings \
  --output schedule_next_week.json
```

Request filenames define arrival order. The first valid request keeps a
contested time slot; later conflicting requests are placed in the JSON
`conflicts` array and are not moved to another slot.

The output contains:

- `scheduled`: successfully assigned requests and rooms;
- `conflicts`: valid requests that could not keep their requested slot;
- `invalid_requests`: malformed requests or unknown database values;
- `outside_period`: valid requests outside the selected week;
- `summary`: counts for each result category.

## Run the tests

The unit tests do not require a running database:

```sh
python -m unittest discover -s tests -v
```

## Normal local database

The unseeded development database is separate from the test database. Start it
only when needed:

```sh
docker-compose up -d mysql
```

It listens on port `3306` and uses the `ttrpg_club` database by default.

## Stop the services

Stop the test container without deleting its data:

```sh
docker-compose --profile test stop mysql-test
```

Stop the containers and then stop Colima:

```sh
docker-compose --profile test down
colima stop
```

## Troubleshooting

### Cannot connect to `127.0.0.1:3307`

Confirm that Colima and the test database are running:

```sh
colima status
docker-compose --profile test ps
docker-compose --profile test logs mysql-test
```

If the service is absent or stopped, start it:

```sh
colima start
docker context use colima
docker-compose --profile test up -d mysql-test
```

### Port `3307` is already in use

Set another host port in `.env`, then recreate the service:

```text
MYSQL_TEST_PORT=3308
```

The scheduler reads `MYSQL_TEST_PORT` from the environment. Export the same
value before running it:

```sh
export MYSQL_TEST_PORT=3308
docker-compose --profile test up -d mysql-test
python scripts/build_schedule.py
```

### Schema or fixture changes are not visible

MySQL initialization scripts run only when the test volume is created. To
rebuild the test database, remove only its dedicated test volume:

```sh
docker-compose --profile test down
docker volume rm ttrpg-club-scheduler_mysql_test_data
docker-compose --profile test up -d mysql-test
```

This permanently deletes the current test database contents. It does not
delete the normal `mysql_data` volume.

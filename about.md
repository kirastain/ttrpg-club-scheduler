# Project TTRPG club scheduler

This project is a scheduler system made for an offline TTRPG club set to build a game schedule, book rooms according to their capacity, DMs' preferences, and game timing.

The schedule is weekly

# Data

## Input

DMs provide info for one game per request. The usual request structure is:

1. Game type (one-shot, module) (string)
2. TTRPG system (DND5e, VTM 5, Delta Green, etc.) (slring)
3. Game title (string)
4. Date and time (dd.mm.yyyy hh:mm (24h system))
5. Number of players (string containing a number of players)
6. Game description (string)
7. Additional info (string)

The request is sent as a message via Telegram. The DM's info could be parsed from the sender account, but at the moment we will consider it as another request field

8. DM's name (string)

## Data

Should be a simple database. Here are the tables:

### DM

1. id
2. name (string)
3. Telegram nickname (string)
4. Preferences (string, optional)

### Player

1. id
2. Name
4. Telegram nickname
5. Deposit sum (float)

### Room

1. id
2. Room name (string)
3. Capacity (integer)

### Game type

1. One-shot
2. Module

### Timeslot type

1. Morning
2. Evening
3. All-day

### Game

1. id
2. Title
3. Game type id
4. DM id
5. player id (many to many)
6. description (string)
7. Warnings (string)
8. TTRPG system (string)

### Module

1. id
2. Title (string)
3. dm id
4. player id (many to many)
5. TTRPG system (string)

### Day slot

1. id
2. Date and time (datetime)
3. time type id
4. date
5. room id
6. game id




## Additional notes for the data

* One room has morning (11-17), evening (17-23), and all-day (11-23) booking options. A game can run for any number of hours within its selected option and start at any time within it while still booking the whole period.
* Consider creating another table for TTRPG systems 
* One player could pay either per one game each week, or pay a deposit and the payments could be substracted from that deposit. Payment is sent to each player for all games they are playing next week. The info on payments should be kept for each player and each game, so create the needed tables to keep that info as well

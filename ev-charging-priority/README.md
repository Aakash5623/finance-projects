# Priority queuing for electric vehicle charging hubs

A prototype that decides which vehicle charges first when a charging hub is full.

## Idea

First come, first served can leave a nearly empty car waiting behind one that is almost full. This design ranks vehicles by battery level instead.

| Priority | Battery level |
|---|---|
| High | Below 40% |
| Medium | 40% to 70% |
| Low | Above 70% |
| Paid | Any level, for an extra fee |

## Prototype

- An **Arduino Uno** with a voltage sensor estimates the battery level.
- A **NodeMCU** Wi-Fi board sends it to a Firebase database.
- An **LCD** shows the battery level, free slots and waiting requests.

## Simulation

The queue was simulated in MATLAB with one charging point and with several. The highest average waiting time fell from 0.95 with one to 0.35 with several, in the simulation's time units.

## Limits

- The simulation shows the gain from adding charging points. It does not measure the gain from the priority rule on its own.
- The prototype was not tested at a working charging station.

## Context

B.Tech minor project in electronics and communication engineering at SRM Institute of Science and Technology, November 2023.

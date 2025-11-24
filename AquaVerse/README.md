# 🌊 AquaVerse

**Marine NFT pearl system on Stacks blockchain**

## Overview

AquaVerse is an ocean-themed NFT contract for discovering and trading rare digital pearls from the depths.

## Features

### 🏝️ Core
- **Keeper Finding**: Admin discovers pearls
- **Public Finding**: Divers find their own
- **Batch Finding**: Up to 10 pearls at once

### 💎 Pearl Data
- **Mark**: Unique identifier
- **Reef**: Origin location
- **Current**: Water flow
- **Traits**: Characteristics

### 🛡️ Protection
- **Reef**: Block transfers
- **Divers**: Delegate access
- **Flow Permits**: Transfer rights

### 💰 Market
- Custom pricing
- 5% wave fee (max 20%)
- Auto payments
- Quick list/unlist

## Functions

### User
```clarity
(public-find-pearl mark reef current traits)
(flow-pearl pearl-id sender recipient)
(list-pearl pearl-id price)
(buy-pearl pearl-id)
(activate-reef pearl-id)
(sink-pearl pearl-id)
```

### Admin
```clarity
(find-pearl recipient mark reef current traits)
(batch-find recipient count base-mark reef current)
(add-tide-diver user)
(set-drop-cost new-cost)
(set-wave-rate new-rate)
(calm-tide / stir-tide)
```

### Read
```clarity
(get-pearl-registry pearl-id)
(pearl-balance-of owner)
(total-pearls-found)
(get-pearl-bid pearl-id)
```

## Errors

| Code | Description |
|------|-------------|
| u100 | Keeper only |
| u101 | Not owner |
| u102 | Not found |
| u103 | Tide locked |
| u104 | Max depth |
| u105 | Dive limit |
| u106 | Tide calm |
| u107 | Invalid wave |
| u108 | Pearl exists |
| u109 | No drops |
| u110 | Flow blocked |

## Config

- **Max Depth**: 10,000 pearls
- **Wave**: 5% (0-20%)
- **Cost**: Free
- **Status**: Active

## Deploy

```bash
clarinet deploy --mainnet
clarinet test
```

---

**AquaVerse**: Dive deep, discover pearls. 🌊💎
# PlaylistDAO

A decentralized autonomous organization (DAO) for collaborative playlist curation with preference aggregation on the Stacks blockchain. PlaylistDAO enables communities to collectively discover, vote on, and organize music through democratic governance.

## Overview

PlaylistDAO empowers members to propose songs, vote on submissions, and collaboratively curate playlists. The smart contract implements a voting mechanism where songs must meet a configurable threshold of upvotes to become approved for inclusion in community playlists. This creates a democratic, community-driven approach to playlist curation.

## Features

- **Member Registration**: Open membership model allowing anyone to join the DAO
- **Song Proposals**: Members can propose songs with metadata (title, artist, URI)
- **Democratic Voting**: Upvote/downvote system with configurable approval thresholds
- **Automatic Approval**: Songs automatically approved when meeting voting criteria
- **Playlist Creation**: Members can create themed playlists with custom descriptions
- **Curated Collections**: Only community-approved songs can be added to playlists
- **Preference Aggregation**: Vote counting and scoring system for song popularity
- **Transparent Governance**: All votes and proposals recorded on-chain
- **Vote Integrity**: One vote per member per song to prevent manipulation

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks Blockchain
- **Language**: Clarity (Version 3)
- **Epoch**: Latest

### Contract Architecture

#### Data Structures

**Songs**
```clarity
{
  title: string-ascii (max 100 chars)
  artist: string-ascii (max 100 chars)
  uri: string-ascii (max 256 chars)
  proposer: principal
  upvotes: uint
  downvotes: uint
  approved: bool
  created-at: uint
}
```

**Playlists**
```clarity
{
  name: string-ascii (max 100 chars)
  description: string-ascii (max 256 chars)
  creator: principal
  created-at: uint
  song-count: uint
}
```

**Votes**
```clarity
{
  song-id: uint
  voter: principal
  vote-type: string-ascii ("upvote" or "downvote")
}
```

#### Configurable Parameters

- **Voting Threshold**: Minimum upvotes required for song approval (default: 3)
- Modifiable by contract owner only

#### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action restricted to contract owner |
| u101 | err-not-found | Requested resource does not exist |
| u102 | err-already-voted | Member has already voted on this song |
| u103 | err-already-exists | Song already exists in playlist |
| u104 | err-not-member | Caller is not a registered member |
| u105 | err-song-not-approved | Song has not been approved by vote |
| u106 | err-invalid-playlist | Playlist does not exist |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) >= 2.0.0
- [Node.js](https://nodejs.org/) >= 16.0.0 (for testing)
- [Stacks CLI](https://docs.stacks.co/docs/cli) (for deployment)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd PlaylistDAO
```

2. Navigate to the contract directory:
```bash
cd PlaylistDAO_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests:
```bash
clarinet test
```

5. Check contract syntax:
```bash
clarinet check
```

## Usage Examples

### Register as a Member

```clarity
(contract-call? .PlaylistDAO register-member)
```

### Propose a Song

```clarity
(contract-call? .PlaylistDAO propose-song
  "Bohemian Rhapsody"
  "Queen"
  "ipfs://QmXk8...")
```

Returns the new song ID on success.

### Vote on a Song

Upvote:
```clarity
(contract-call? .PlaylistDAO vote-on-song u0 "upvote")
```

Downvote:
```clarity
(contract-call? .PlaylistDAO vote-on-song u0 "downvote")
```

### Create a Playlist

```clarity
(contract-call? .PlaylistDAO create-playlist
  "Classic Rock Hits"
  "The best classic rock songs voted by the community")
```

Returns the new playlist ID on success.

### Add Song to Playlist

```clarity
(contract-call? .PlaylistDAO add-song-to-playlist u0 u0)
```

Only approved songs can be added to playlists.

### Query Song Details

```clarity
(contract-call? .PlaylistDAO get-song u0)
```

### Check Song Score

```clarity
(contract-call? .PlaylistDAO get-song-score u0)
```

Returns the net score (upvotes - downvotes).

### Verify Membership

```clarity
(contract-call? .PlaylistDAO is-member 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## Contract Functions Documentation

### Public Functions

#### register-member
```clarity
(define-public (register-member))
```
Registers the transaction sender as a DAO member. Anyone can become a member.

**Returns**: `(ok true)`

---

#### propose-song
```clarity
(define-public (propose-song
  (title (string-ascii 100))
  (artist (string-ascii 100))
  (uri (string-ascii 256))))
```
Proposes a new song for community voting.

**Parameters**:
- `title`: Song title (max 100 characters)
- `artist`: Artist name (max 100 characters)
- `uri`: Resource URI for the song (max 256 characters)

**Requirements**:
- Caller must be a registered member

**Returns**: `(ok uint)` - The new song ID

**Errors**: `err-not-member`

---

#### vote-on-song
```clarity
(define-public (vote-on-song
  (song-id uint)
  (vote-type (string-ascii 10))))
```
Casts a vote on a proposed song. Automatically approves songs that meet the threshold.

**Parameters**:
- `song-id`: ID of the song to vote on
- `vote-type`: Either "upvote" or "downvote"

**Requirements**:
- Caller must be a registered member
- Caller cannot have already voted on this song
- Song must exist

**Approval Logic**:
- Song is approved when `upvotes >= voting-threshold` AND `upvotes > downvotes`

**Returns**: `(ok true)`

**Errors**: `err-not-member`, `err-not-found`, `err-already-voted`

---

#### create-playlist
```clarity
(define-public (create-playlist
  (name (string-ascii 100))
  (description (string-ascii 256))))
```
Creates a new playlist.

**Parameters**:
- `name`: Playlist name (max 100 characters)
- `description`: Playlist description (max 256 characters)

**Requirements**:
- Caller must be a registered member

**Returns**: `(ok uint)` - The new playlist ID

**Errors**: `err-not-member`

---

#### add-song-to-playlist
```clarity
(define-public (add-song-to-playlist
  (playlist-id uint)
  (song-id uint)))
```
Adds an approved song to a playlist.

**Parameters**:
- `playlist-id`: ID of the target playlist
- `song-id`: ID of the song to add

**Requirements**:
- Caller must be a registered member
- Song must be approved by voting
- Song cannot already be in the playlist
- Playlist must exist

**Returns**: `(ok true)`

**Errors**: `err-not-member`, `err-not-found`, `err-song-not-approved`, `err-already-exists`, `err-invalid-playlist`

---

#### set-voting-threshold
```clarity
(define-public (set-voting-threshold (new-threshold uint)))
```
Updates the minimum votes required for song approval.

**Parameters**:
- `new-threshold`: New minimum upvote threshold

**Requirements**:
- Caller must be the contract owner

**Returns**: `(ok true)`

**Errors**: `err-owner-only`

---

### Read-Only Functions

#### is-member
```clarity
(define-read-only (is-member (account principal)))
```
Checks if an address is a registered member.

**Returns**: `bool`

---

#### get-song
```clarity
(define-read-only (get-song (song-id uint)))
```
Retrieves all details for a song.

**Returns**: `(optional song-data)` or `none` if not found

---

#### get-vote
```clarity
(define-read-only (get-vote (song-id uint) (voter principal)))
```
Gets the vote record for a specific song and voter.

**Returns**: `(optional vote-data)` or `none` if no vote exists

---

#### get-playlist
```clarity
(define-read-only (get-playlist (playlist-id uint)))
```
Retrieves all details for a playlist.

**Returns**: `(optional playlist-data)` or `none` if not found

---

#### is-song-in-playlist
```clarity
(define-read-only (is-song-in-playlist (playlist-id uint) (song-id uint)))
```
Checks if a song is in a playlist.

**Returns**: `bool`

---

#### get-next-song-id
```clarity
(define-read-only (get-next-song-id))
```
Gets the ID that will be assigned to the next proposed song.

**Returns**: `(ok uint)`

---

#### get-next-playlist-id
```clarity
(define-read-only (get-next-playlist-id))
```
Gets the ID that will be assigned to the next created playlist.

**Returns**: `(ok uint)`

---

#### get-voting-threshold
```clarity
(define-read-only (get-voting-threshold))
```
Gets the current voting threshold.

**Returns**: `(ok uint)`

---

#### get-song-score
```clarity
(define-read-only (get-song-score (song-id uint)))
```
Calculates the net score for a song (upvotes minus downvotes).

**Returns**: `(ok int)` or `err-not-found`

---

## Deployment Guide

### Local Development (Devnet)

1. Start the Clarinet console:
```bash
clarinet console
```

2. Deploy and interact with the contract in the REPL.

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

3. Verify deployment:
```bash
clarinet deployments check --testnet
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml`

2. Ensure thorough testing on testnet first

3. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

4. Verify the contract on a Stacks explorer

### Post-Deployment Configuration

After deployment, the contract owner should:

1. Register as the first member
2. Set appropriate voting threshold based on expected community size
3. Announce contract address to the community
4. Monitor initial proposals and votes

## Security Considerations

### Implemented Security Features

- **Access Control**: Member-only functions prevent unauthorized access
- **Vote Integrity**: One vote per member per song enforced on-chain
- **Owner Restrictions**: Critical parameters only modifiable by contract owner
- **Input Validation**: String length limits prevent excessive data storage
- **Duplicate Prevention**: Songs cannot be added to playlists multiple times
- **Approval Gates**: Only community-approved songs can be added to playlists

### Best Practices

- **Review Proposals**: Members should verify song URIs before voting
- **Threshold Tuning**: Set voting threshold appropriate to community size
- **Regular Monitoring**: Track voting patterns for potential manipulation
- **URI Validation**: Ensure song URIs point to legitimate resources
- **Rate Limiting**: Consider implementing proposal limits in future versions

### Known Limitations

- **No Vote Changing**: Once cast, votes cannot be modified or withdrawn
- **No Song Removal**: Songs cannot be removed once proposed
- **No Playlist Editing**: Playlists cannot be modified after song addition
- **Storage Growth**: Unlimited proposals could lead to data growth
- **No Delegation**: Members must vote directly, no proxy voting

### Audit Recommendations

Before mainnet deployment, consider:
- Formal security audit by Clarity experts
- Economic modeling of voting incentives
- Community testing period on testnet
- Gas cost optimization analysis
- Edge case testing for all functions

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with clear description

## License

This project is open source. Please check the LICENSE file for details.

## Support

For questions, issues, or suggestions:
- Open an issue on GitHub
- Review existing documentation
- Check Clarity language references

## Acknowledgments

Built with Clarity on the Stacks blockchain, leveraging Bitcoin's security for decentralized music curation.

;; title: PlaylistDAO
;; version: 1.0.0
;; summary: A collaborative playlist curation DAO with preference aggregation
;; description: Allows members to propose songs, vote on them, and curate playlists collectively

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-voted (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-not-member (err u104))
(define-constant err-song-not-approved (err u105))
(define-constant err-invalid-playlist (err u106))

;; data vars
(define-data-var next-song-id uint u0)
(define-data-var next-playlist-id uint u0)
(define-data-var voting-threshold uint u3) ;; minimum votes needed for approval

;; data maps

;; Member management
(define-map members principal bool)

;; Song structure: stores proposed songs
(define-map songs
    uint
    {
        title: (string-ascii 100),
        artist: (string-ascii 100),
        uri: (string-ascii 256),
        proposer: principal,
        upvotes: uint,
        downvotes: uint,
        approved: bool,
        created-at: uint
    }
)

;; Track votes per song per member
(define-map song-votes
    { song-id: uint, voter: principal }
    { vote-type: (string-ascii 10) } ;; "upvote" or "downvote"
)

;; Playlist structure
(define-map playlists
    uint
    {
        name: (string-ascii 100),
        description: (string-ascii 256),
        creator: principal,
        created-at: uint,
        song-count: uint
    }
)

;; Track songs in playlists
(define-map playlist-songs
    { playlist-id: uint, song-id: uint }
    { added-at: uint, added-by: principal }
)

;; public functions

;; Register as a DAO member
(define-public (register-member)
    (ok (map-set members tx-sender true))
)

;; Propose a new song
(define-public (propose-song (title (string-ascii 100)) (artist (string-ascii 100)) (uri (string-ascii 256)))
    (let
        (
            (song-id (var-get next-song-id))
        )
        (asserts! (is-member tx-sender) err-not-member)
        (map-set songs song-id {
            title: title,
            artist: artist,
            uri: uri,
            proposer: tx-sender,
            upvotes: u0,
            downvotes: u0,
            approved: false,
            created-at: stacks-block-height
        })
        (var-set next-song-id (+ song-id u1))
        (ok song-id)
    )
)

;; Vote on a song (upvote or downvote)
(define-public (vote-on-song (song-id uint) (vote-type (string-ascii 10)))
    (let
        (
            (song (unwrap! (map-get? songs song-id) err-not-found))
            (vote-key { song-id: song-id, voter: tx-sender })
        )
        (asserts! (is-member tx-sender) err-not-member)
        (asserts! (is-none (map-get? song-votes vote-key)) err-already-voted)

        ;; Record the vote
        (map-set song-votes vote-key { vote-type: vote-type })

        ;; Update vote counts
        (if (is-eq vote-type "upvote")
            (map-set songs song-id (merge song { upvotes: (+ (get upvotes song) u1) }))
            (map-set songs song-id (merge song { downvotes: (+ (get downvotes song) u1) }))
        )

        ;; Check if song should be approved (upvotes >= threshold and upvotes > downvotes)
        (let
            (
                (updated-song (unwrap! (map-get? songs song-id) err-not-found))
            )
            (if (and
                    (>= (get upvotes updated-song) (var-get voting-threshold))
                    (> (get upvotes updated-song) (get downvotes updated-song))
                )
                (map-set songs song-id (merge updated-song { approved: true }))
                false
            )
        )

        (ok true)
    )
)

;; Create a new playlist
(define-public (create-playlist (name (string-ascii 100)) (description (string-ascii 256)))
    (let
        (
            (playlist-id (var-get next-playlist-id))
        )
        (asserts! (is-member tx-sender) err-not-member)
        (map-set playlists playlist-id {
            name: name,
            description: description,
            creator: tx-sender,
            created-at: stacks-block-height,
            song-count: u0
        })
        (var-set next-playlist-id (+ playlist-id u1))
        (ok playlist-id)
    )
)

;; Add an approved song to a playlist
(define-public (add-song-to-playlist (playlist-id uint) (song-id uint))
    (let
        (
            (playlist (unwrap! (map-get? playlists playlist-id) err-invalid-playlist))
            (song (unwrap! (map-get? songs song-id) err-not-found))
            (playlist-song-key { playlist-id: playlist-id, song-id: song-id })
        )
        (asserts! (is-member tx-sender) err-not-member)
        (asserts! (get approved song) err-song-not-approved)
        (asserts! (is-none (map-get? playlist-songs playlist-song-key)) err-already-exists)

        ;; Add song to playlist
        (map-set playlist-songs playlist-song-key {
            added-at: stacks-block-height,
            added-by: tx-sender
        })

        ;; Update playlist song count
        (map-set playlists playlist-id
            (merge playlist { song-count: (+ (get song-count playlist) u1) })
        )

        (ok true)
    )
)

;; Update voting threshold (owner only)
(define-public (set-voting-threshold (new-threshold uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (var-set voting-threshold new-threshold))
    )
)

;; read only functions

;; Check if an address is a member
(define-read-only (is-member (account principal))
    (default-to false (map-get? members account))
)

;; Get song details
(define-read-only (get-song (song-id uint))
    (map-get? songs song-id)
)

;; Get vote for a specific song and voter
(define-read-only (get-vote (song-id uint) (voter principal))
    (map-get? song-votes { song-id: song-id, voter: voter })
)

;; Get playlist details
(define-read-only (get-playlist (playlist-id uint))
    (map-get? playlists playlist-id)
)

;; Check if a song is in a playlist
(define-read-only (is-song-in-playlist (playlist-id uint) (song-id uint))
    (is-some (map-get? playlist-songs { playlist-id: playlist-id, song-id: song-id }))
)

;; Get current song ID counter
(define-read-only (get-next-song-id)
    (ok (var-get next-song-id))
)

;; Get current playlist ID counter
(define-read-only (get-next-playlist-id)
    (ok (var-get next-playlist-id))
)

;; Get current voting threshold
(define-read-only (get-voting-threshold)
    (ok (var-get voting-threshold))
)

;; Calculate song score (upvotes - downvotes)
(define-read-only (get-song-score (song-id uint))
    (match (map-get? songs song-id)
        song (ok (- (get upvotes song) (get downvotes song)))
        err-not-found
    )
)

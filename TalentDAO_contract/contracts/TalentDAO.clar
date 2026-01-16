;; title: TalentDAO
;; version: 1.0.0
;; summary: Artist community governance platform for creative talent selection
;; description: Reputation-weighted voting mechanics for performance opportunity allocation

;; traits
;;

;; token definitions
;; Reputation token for weighted voting
(define-fungible-token reputation-token)

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_ARTIST_EXISTS (err u101))
(define-constant ERR_ARTIST_NOT_FOUND (err u102))
(define-constant ERR_OPPORTUNITY_NOT_FOUND (err u103))
(define-constant ERR_ALREADY_VOTED (err u104))
(define-constant ERR_VOTING_CLOSED (err u105))
(define-constant ERR_INVALID_AMOUNT (err u106))
(define-constant ERR_INSUFFICIENT_REPUTATION (err u107))
(define-constant ERR_OPPORTUNITY_EXISTS (err u108))
(define-constant ERR_NOMINATION_EXISTS (err u109))
(define-constant ERR_NOT_NOMINATED (err u110))
(define-constant ERR_SELF_VOTE (err u111))

;; Minimum reputation to create opportunities or nominate
(define-constant MIN_REPUTATION_TO_CREATE u100)
(define-constant MIN_REPUTATION_TO_VOTE u10)
(define-constant INITIAL_REPUTATION u50)

;; data vars
(define-data-var artist-count uint u0)
(define-data-var opportunity-count uint u0)
(define-data-var dao-treasury uint u0)

;; data maps

;; Artist profiles with reputation
(define-map artists
    principal
    {
        name: (string-utf8 100),
        bio: (string-utf8 500),
        specialty: (string-utf8 50),
        joined-at: uint,
        is-active: bool
    }
)

;; Performance opportunities
(define-map opportunities
    uint
    {
        title: (string-utf8 200),
        description: (string-utf8 1000),
        creator: principal,
        slots: uint,
        voting-deadline: uint,
        is-active: bool,
        created-at: uint
    }
)

;; Nominations for opportunities (artist nominated for an opportunity)
(define-map nominations
    { opportunity-id: uint, artist: principal }
    {
        nominator: principal,
        votes: uint,
        nominated-at: uint
    }
)

;; Track votes cast by users on nominations
(define-map votes
    { opportunity-id: uint, voter: principal, nominee: principal }
    { weight: uint, cast-at: uint }
)

;; Track total votes received per nomination
(define-map nomination-votes
    { opportunity-id: uint, artist: principal }
    uint
)

;; List of nominees per opportunity (for iteration tracking)
(define-map opportunity-nominees
    uint
    (list 50 principal)
)

;; public functions

;; Register as an artist in the DAO
(define-public (register-artist (name (string-utf8 100)) (bio (string-utf8 500)) (specialty (string-utf8 50)))
    (let
        (
            (caller tx-sender)
        )
        ;; Check if artist already exists
        (asserts! (is-none (map-get? artists caller)) ERR_ARTIST_EXISTS)

        ;; Create artist profile
        (map-set artists caller {
            name: name,
            bio: bio,
            specialty: specialty,
            joined-at: stacks-block-height,
            is-active: true
        })

        ;; Mint initial reputation tokens
        (try! (ft-mint? reputation-token INITIAL_REPUTATION caller))

        ;; Increment artist count
        (var-set artist-count (+ (var-get artist-count) u1))

        (ok true)
    )
)

;; Create a new performance opportunity
(define-public (create-opportunity
    (title (string-utf8 200))
    (description (string-utf8 1000))
    (slots uint)
    (voting-blocks uint))
    (let
        (
            (caller tx-sender)
            (opp-id (+ (var-get opportunity-count) u1))
            (caller-reputation (ft-get-balance reputation-token caller))
        )
        ;; Must be registered artist
        (asserts! (is-some (map-get? artists caller)) ERR_ARTIST_NOT_FOUND)

        ;; Must have minimum reputation
        (asserts! (>= caller-reputation MIN_REPUTATION_TO_CREATE) ERR_INSUFFICIENT_REPUTATION)

        ;; Slots must be valid
        (asserts! (> slots u0) ERR_INVALID_AMOUNT)

        ;; Create opportunity
        (map-set opportunities opp-id {
            title: title,
            description: description,
            creator: caller,
            slots: slots,
            voting-deadline: (+ stacks-block-height voting-blocks),
            is-active: true,
            created-at: stacks-block-height
        })

        ;; Initialize empty nominees list
        (map-set opportunity-nominees opp-id (list))

        ;; Increment opportunity count
        (var-set opportunity-count opp-id)

        (ok opp-id)
    )
)

;; Nominate an artist for an opportunity
(define-public (nominate-artist (opportunity-id uint) (artist principal))
    (let
        (
            (caller tx-sender)
            (opportunity (unwrap! (map-get? opportunities opportunity-id) ERR_OPPORTUNITY_NOT_FOUND))
            (caller-reputation (ft-get-balance reputation-token caller))
            (current-nominees (default-to (list) (map-get? opportunity-nominees opportunity-id)))
        )
        ;; Opportunity must be active
        (asserts! (get is-active opportunity) ERR_VOTING_CLOSED)

        ;; Must be before deadline
        (asserts! (< stacks-block-height (get voting-deadline opportunity)) ERR_VOTING_CLOSED)

        ;; Artist must exist
        (asserts! (is-some (map-get? artists artist)) ERR_ARTIST_NOT_FOUND)

        ;; Caller must be registered
        (asserts! (is-some (map-get? artists caller)) ERR_ARTIST_NOT_FOUND)

        ;; Must have minimum reputation
        (asserts! (>= caller-reputation MIN_REPUTATION_TO_VOTE) ERR_INSUFFICIENT_REPUTATION)

        ;; Cannot nominate same artist twice
        (asserts! (is-none (map-get? nominations { opportunity-id: opportunity-id, artist: artist })) ERR_NOMINATION_EXISTS)

        ;; Create nomination
        (map-set nominations
            { opportunity-id: opportunity-id, artist: artist }
            {
                nominator: caller,
                votes: u0,
                nominated-at: stacks-block-height
            }
        )

        ;; Initialize vote count
        (map-set nomination-votes { opportunity-id: opportunity-id, artist: artist } u0)

        ;; Add to nominees list
        (map-set opportunity-nominees opportunity-id
            (unwrap! (as-max-len? (append current-nominees artist) u50) ERR_INVALID_AMOUNT))

        (ok true)
    )
)

;; Cast a reputation-weighted vote for a nominated artist
(define-public (vote-for-artist (opportunity-id uint) (nominee principal))
    (let
        (
            (caller tx-sender)
            (opportunity (unwrap! (map-get? opportunities opportunity-id) ERR_OPPORTUNITY_NOT_FOUND))
            (nomination (unwrap! (map-get? nominations { opportunity-id: opportunity-id, artist: nominee }) ERR_NOT_NOMINATED))
            (voter-reputation (ft-get-balance reputation-token caller))
            (current-votes (default-to u0 (map-get? nomination-votes { opportunity-id: opportunity-id, artist: nominee })))
        )
        ;; Opportunity must be active
        (asserts! (get is-active opportunity) ERR_VOTING_CLOSED)

        ;; Must be before deadline
        (asserts! (< stacks-block-height (get voting-deadline opportunity)) ERR_VOTING_CLOSED)

        ;; Caller must be registered artist
        (asserts! (is-some (map-get? artists caller)) ERR_ARTIST_NOT_FOUND)

        ;; Must have minimum reputation to vote
        (asserts! (>= voter-reputation MIN_REPUTATION_TO_VOTE) ERR_INSUFFICIENT_REPUTATION)

        ;; Cannot vote for self
        (asserts! (not (is-eq caller nominee)) ERR_SELF_VOTE)

        ;; Cannot vote twice for same nomination
        (asserts! (is-none (map-get? votes { opportunity-id: opportunity-id, voter: caller, nominee: nominee })) ERR_ALREADY_VOTED)

        ;; Record the vote with reputation weight
        (map-set votes
            { opportunity-id: opportunity-id, voter: caller, nominee: nominee }
            { weight: voter-reputation, cast-at: stacks-block-height }
        )

        ;; Update total votes for this nomination (reputation-weighted)
        (map-set nomination-votes
            { opportunity-id: opportunity-id, artist: nominee }
            (+ current-votes voter-reputation)
        )

        ;; Update nomination record
        (map-set nominations
            { opportunity-id: opportunity-id, artist: nominee }
            (merge nomination { votes: (+ (get votes nomination) u1) })
        )

        (ok voter-reputation)
    )
)

;; Close voting for an opportunity (can be called by creator or after deadline)
(define-public (close-opportunity (opportunity-id uint))
    (let
        (
            (caller tx-sender)
            (opportunity (unwrap! (map-get? opportunities opportunity-id) ERR_OPPORTUNITY_NOT_FOUND))
        )
        ;; Must be creator or past deadline
        (asserts!
            (or
                (is-eq caller (get creator opportunity))
                (>= stacks-block-height (get voting-deadline opportunity))
            )
            ERR_NOT_AUTHORIZED
        )

        ;; Must still be active
        (asserts! (get is-active opportunity) ERR_VOTING_CLOSED)

        ;; Close the opportunity
        (map-set opportunities opportunity-id
            (merge opportunity { is-active: false })
        )

        (ok true)
    )
)

;; Award reputation to an artist (only contract owner)
(define-public (award-reputation (artist principal) (amount uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
        (asserts! (is-some (map-get? artists artist)) ERR_ARTIST_NOT_FOUND)
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (ft-mint? reputation-token amount artist)
    )
)

;; Update artist profile
(define-public (update-profile (name (string-utf8 100)) (bio (string-utf8 500)) (specialty (string-utf8 50)))
    (let
        (
            (caller tx-sender)
            (artist (unwrap! (map-get? artists caller) ERR_ARTIST_NOT_FOUND))
        )
        (map-set artists caller
            (merge artist {
                name: name,
                bio: bio,
                specialty: specialty
            })
        )
        (ok true)
    )
)

;; Deactivate artist (self or owner)
(define-public (deactivate-artist (artist principal))
    (let
        (
            (caller tx-sender)
            (artist-data (unwrap! (map-get? artists artist) ERR_ARTIST_NOT_FOUND))
        )
        (asserts! (or (is-eq caller artist) (is-eq caller CONTRACT_OWNER)) ERR_NOT_AUTHORIZED)
        (map-set artists artist (merge artist-data { is-active: false }))
        (ok true)
    )
)

;; read only functions

;; Get artist profile
(define-read-only (get-artist (artist principal))
    (map-get? artists artist)
)

;; Get artist reputation
(define-read-only (get-reputation (artist principal))
    (ft-get-balance reputation-token artist)
)

;; Get opportunity details
(define-read-only (get-opportunity (opportunity-id uint))
    (map-get? opportunities opportunity-id)
)

;; Get nomination details
(define-read-only (get-nomination (opportunity-id uint) (artist principal))
    (map-get? nominations { opportunity-id: opportunity-id, artist: artist })
)

;; Get weighted votes for a nomination
(define-read-only (get-nomination-votes (opportunity-id uint) (artist principal))
    (default-to u0 (map-get? nomination-votes { opportunity-id: opportunity-id, artist: artist }))
)

;; Get vote record
(define-read-only (get-vote (opportunity-id uint) (voter principal) (nominee principal))
    (map-get? votes { opportunity-id: opportunity-id, voter: voter, nominee: nominee })
)

;; Check if voting is open for an opportunity
(define-read-only (is-voting-open (opportunity-id uint))
    (match (map-get? opportunities opportunity-id)
        opportunity (and
            (get is-active opportunity)
            (< stacks-block-height (get voting-deadline opportunity))
        )
        false
    )
)

;; Get total artist count
(define-read-only (get-artist-count)
    (var-get artist-count)
)

;; Get total opportunity count
(define-read-only (get-opportunity-count)
    (var-get opportunity-count)
)

;; Get list of nominees for an opportunity
(define-read-only (get-opportunity-nominees (opportunity-id uint))
    (default-to (list) (map-get? opportunity-nominees opportunity-id))
)

;; Check if artist is registered
(define-read-only (is-registered (artist principal))
    (is-some (map-get? artists artist))
)

;; Get minimum reputation requirements
(define-read-only (get-reputation-requirements)
    {
        to-create: MIN_REPUTATION_TO_CREATE,
        to-vote: MIN_REPUTATION_TO_VOTE,
        initial: INITIAL_REPUTATION
    }
)

;; private functions
;;

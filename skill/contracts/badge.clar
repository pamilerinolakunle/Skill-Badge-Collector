;; Skill Badge Collector Smart Contract
;; A platform for issuing, collecting, and verifying skill badges

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-already-claimed (err u105))
(define-constant err-not-issuer (err u106))
(define-constant err-badge-revoked (err u107))
(define-constant err-invalid-principal (err u108))

;; Data Variables
(define-data-var next-badge-id uint u1)
(define-data-var next-collection-id uint u1)

;; Data Maps
(define-map badges
    uint
    {
        name: (string-ascii 50),
        description: (string-ascii 200),
        issuer: principal,
        category: (string-ascii 30),
        total-issued: uint,
        active: bool,
        created-at: uint
    }
)

(define-map user-badges
    {user: principal, badge-id: uint}
    {
        awarded-at: uint,
        issuer: principal,
        verification-url: (string-ascii 100),
        revoked: bool,
        collection-id: uint
    }
)

(define-map badge-issuers
    principal
    {
        name: (string-ascii 50),
        verified: bool,
        total-issued: uint,
        registered-at: uint
    }
)

(define-map user-collections
    {user: principal, collection-id: uint}
    {
        name: (string-ascii 50),
        description: (string-ascii 150),
        badge-count: uint,
        created-at: uint
    }
)

(define-map collection-badges
    {collection-id: uint, badge-id: uint}
    bool
)

(define-map user-stats
    principal
    {
        total-badges: uint,
        total-collections: uint,
        reputation-score: uint
    }
)

;; Private functions for validation
(define-private (is-valid-principal (address principal))
    (not (is-eq address contract-owner))
)

(define-private (is-valid-string (input (string-ascii 200)))
    (and (> (len input) u0) (<= (len input) u200))
)

(define-private (is-valid-short-string (input (string-ascii 50)))
    (and (> (len input) u0) (<= (len input) u50))
)

(define-private (is-valid-category (input (string-ascii 30)))
    (and (> (len input) u0) (<= (len input) u30))
)

(define-private (is-valid-url (input (string-ascii 100)))
    (and (>= (len input) u0) (<= (len input) u100))
)

(define-private (is-valid-description (input (string-ascii 150)))
    (and (> (len input) u0) (<= (len input) u150))
)

;; Read-only functions
(define-read-only (get-badge (badge-id uint))
    (map-get? badges badge-id)
)

(define-read-only (get-user-badge (user principal) (badge-id uint))
    (map-get? user-badges {user: user, badge-id: badge-id})
)

(define-read-only (get-issuer-info (issuer principal))
    (map-get? badge-issuers issuer)
)

(define-read-only (get-user-stats (user principal))
    (default-to 
        {total-badges: u0, total-collections: u0, reputation-score: u0}
        (map-get? user-stats user)
    )
)

(define-read-only (has-badge (user principal) (badge-id uint))
    (match (map-get? user-badges {user: user, badge-id: badge-id})
        badge-data (not (get revoked badge-data))
        false
    )
)

(define-read-only (get-user-collection (user principal) (collection-id uint))
    (map-get? user-collections {user: user, collection-id: collection-id})
)

(define-read-only (is-badge-in-collection (collection-id uint) (badge-id uint))
    (default-to false (map-get? collection-badges {collection-id: collection-id, badge-id: badge-id}))
)

(define-read-only (get-next-badge-id)
    (var-get next-badge-id)
)

;; Public functions
(define-public (register-issuer (name (string-ascii 50)))
    (let ((issuer tx-sender))
        (asserts! (is-valid-short-string name) err-invalid-input)
        (asserts! (is-none (map-get? badge-issuers issuer)) err-already-exists)
        (ok (map-set badge-issuers issuer
            {
                name: name,
                verified: false,
                total-issued: u0,
                registered-at: block-height
            }
        ))
    )
)

(define-public (create-badge 
    (name (string-ascii 50))
    (description (string-ascii 200))
    (category (string-ascii 30)))
    (let 
        (
            (badge-id (var-get next-badge-id))
            (issuer tx-sender)
        )
        (asserts! (is-valid-short-string name) err-invalid-input)
        (asserts! (is-valid-string description) err-invalid-input)
        (asserts! (is-valid-category category) err-invalid-input)
        (asserts! (is-some (map-get? badge-issuers issuer)) err-unauthorized)
        (map-set badges badge-id
            {
                name: name,
                description: description,
                issuer: issuer,
                category: category,
                total-issued: u0,
                active: true,
                created-at: block-height
            }
        )
        (var-set next-badge-id (+ badge-id u1))
        (ok badge-id)
    )
)

(define-public (award-badge 
    (recipient principal)
    (badge-id uint)
    (verification-url (string-ascii 100)))
    (let
        (
            (badge-data (unwrap! (map-get? badges badge-id) err-not-found))
            (issuer tx-sender)
            (validated-recipient recipient)
        )
        (asserts! (not (is-eq validated-recipient issuer)) err-invalid-principal)
        (asserts! (is-valid-url verification-url) err-invalid-input)
        (asserts! (is-eq issuer (get issuer badge-data)) err-not-issuer)
        (asserts! (get active badge-data) err-badge-revoked)
        (asserts! (is-none (map-get? user-badges {user: validated-recipient, badge-id: badge-id})) err-already-claimed)
        
        (map-set user-badges {user: validated-recipient, badge-id: badge-id}
            {
                awarded-at: block-height,
                issuer: issuer,
                verification-url: verification-url,
                revoked: false,
                collection-id: u0
            }
        )
        
        (map-set badges badge-id (merge badge-data {total-issued: (+ (get total-issued badge-data) u1)}))
        
        (match (map-get? badge-issuers issuer)
            issuer-info (map-set badge-issuers issuer 
                (merge issuer-info {total-issued: (+ (get total-issued issuer-info) u1)}))
            false
        )
        
        (let ((stats (get-user-stats validated-recipient)))
            (map-set user-stats validated-recipient
                (merge stats {
                    total-badges: (+ (get total-badges stats) u1),
                    reputation-score: (+ (get reputation-score stats) u10)
                })
            )
        )
        (ok true)
    )
)

(define-public (revoke-badge (user principal) (badge-id uint))
    (let
        (
            (badge-data (unwrap! (map-get? badges badge-id) err-not-found))
            (validated-user user)
            (user-badge (unwrap! (map-get? user-badges {user: validated-user, badge-id: badge-id}) err-not-found))
        )
        (asserts! (not (is-eq validated-user tx-sender)) err-invalid-principal)
        (asserts! (is-eq tx-sender (get issuer badge-data)) err-not-issuer)
        (asserts! (not (get revoked user-badge)) err-badge-revoked)
        
        (map-set user-badges {user: validated-user, badge-id: badge-id}
            (merge user-badge {revoked: true})
        )
        (ok true)
    )
)

(define-public (create-collection (name (string-ascii 50)) (description (string-ascii 150)))
    (let
        (
            (collection-id (var-get next-collection-id))
            (user tx-sender)
        )
        (asserts! (is-valid-short-string name) err-invalid-input)
        (asserts! (is-valid-description description) err-invalid-input)
        (map-set user-collections {user: user, collection-id: collection-id}
            {
                name: name,
                description: description,
                badge-count: u0,
                created-at: block-height
            }
        )
        (var-set next-collection-id (+ collection-id u1))
        
        (let ((stats (get-user-stats user)))
            (map-set user-stats user
                (merge stats {total-collections: (+ (get total-collections stats) u1)})
            )
        )
        (ok collection-id)
    )
)

(define-public (add-badge-to-collection (collection-id uint) (badge-id uint))
    (let
        (
            (user tx-sender)
            (collection (unwrap! (map-get? user-collections {user: user, collection-id: collection-id}) err-not-found))
        )
        (asserts! (has-badge user badge-id) err-not-found)
        (asserts! (not (is-badge-in-collection collection-id badge-id)) err-already-exists)
        
        (map-set collection-badges {collection-id: collection-id, badge-id: badge-id} true)
        (map-set user-collections {user: user, collection-id: collection-id}
            (merge collection {badge-count: (+ (get badge-count collection) u1)})
        )
        
        (match (map-get? user-badges {user: user, badge-id: badge-id})
            user-badge (map-set user-badges {user: user, badge-id: badge-id}
                (merge user-badge {collection-id: collection-id}))
            false
        )
        (ok true)
    )
)

(define-public (verify-issuer (issuer principal))
    (let ((validated-issuer issuer))
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (not (is-eq validated-issuer contract-owner)) err-invalid-principal)
        (match (map-get? badge-issuers validated-issuer)
            issuer-info (ok (map-set badge-issuers validated-issuer (merge issuer-info {verified: true})))
            err-not-found
        )
    )
)

(define-public (deactivate-badge (badge-id uint))
    (let ((badge-data (unwrap! (map-get? badges badge-id) err-not-found)))
        (asserts! (is-eq tx-sender (get issuer badge-data)) err-not-issuer)
        (ok (map-set badges badge-id (merge badge-data {active: false})))
    )
)

(define-public (reactivate-badge (badge-id uint))
    (let ((badge-data (unwrap! (map-get? badges badge-id) err-not-found)))
        (asserts! (is-eq tx-sender (get issuer badge-data)) err-not-issuer)
        (ok (map-set badges badge-id (merge badge-data {active: true})))
    )
)
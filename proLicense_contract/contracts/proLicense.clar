;; title: proLicense
;; version: 1.0.0
;; summary: Verifies professional occupational licenses on-chain
;; description: Creates an on-chain, read-only proof of professional licenses,
;; enabling instant, trustless validation of certified status.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-license (err u103))
(define-constant err-license-expired (err u104))
(define-constant err-license-revoked (err u105))

;; data vars
;;
(define-data-var license-counter uint u0)

;; data maps
;;
;; Main license registry mapping license-id to license details
(define-map licenses
    { license-id: uint }
    {
        holder: principal,
        profession: (string-ascii 100),
        license-number: (string-ascii 50),
        issuing-authority: (string-ascii 100),
        issue-date: uint,
        expiry-date: uint,
        status: (string-ascii 20),
        verification-hash: (buff 32)
    }
)

;; Mapping from holder address to their license IDs
(define-map holder-licenses
    { holder: principal }
    { license-ids: (list 50 uint) }
)

;; Mapping from license-number to license-id for quick lookup
(define-map license-number-index
    { license-number: (string-ascii 50) }
    { license-id: uint }
)

;; Authorized issuers who can register licenses
(define-map authorized-issuers
    { issuer: principal }
    { authorized: bool, authority-name: (string-ascii 100) }
)

;; public functions
;;

;; Initialize contract and authorize the deployer as the first issuer
(define-public (initialize)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set authorized-issuers
            { issuer: contract-owner }
            { authorized: true, authority-name: "Contract Owner" }
        ))
    )
)

;; Add or remove authorized issuers (only contract owner)
(define-public (set-authorized-issuer (issuer principal) (authorized bool) (authority-name (string-ascii 100)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set authorized-issuers
            { issuer: issuer }
            { authorized: authorized, authority-name: authority-name }
        ))
    )
)

;; Register a new professional license
(define-public (register-license
    (holder principal)
    (profession (string-ascii 100))
    (license-number (string-ascii 50))
    (issuing-authority (string-ascii 100))
    (issue-date uint)
    (expiry-date uint)
    (verification-hash (buff 32))
)
    (let
        (
            (new-license-id (+ (var-get license-counter) u1))
            (issuer-info (map-get? authorized-issuers { issuer: tx-sender }))
        )
        ;; Check if sender is authorized issuer
        (asserts! (is-some issuer-info) err-owner-only)
        (asserts! (get authorized (unwrap-panic issuer-info)) err-owner-only)

        ;; Check if license number already exists
        (asserts! (is-none (map-get? license-number-index { license-number: license-number })) err-already-exists)

        ;; Register the license
        (map-set licenses
            { license-id: new-license-id }
            {
                holder: holder,
                profession: profession,
                license-number: license-number,
                issuing-authority: issuing-authority,
                issue-date: issue-date,
                expiry-date: expiry-date,
                status: "active",
                verification-hash: verification-hash
            }
        )

        ;; Index by license number
        (map-set license-number-index
            { license-number: license-number }
            { license-id: new-license-id }
        )

        ;; Add to holder's license list
        (match (map-get? holder-licenses { holder: holder })
            existing-licenses
                (map-set holder-licenses
                    { holder: holder }
                    { license-ids: (unwrap-panic (as-max-len? (append (get license-ids existing-licenses) new-license-id) u50)) }
                )
            (map-set holder-licenses
                { holder: holder }
                { license-ids: (list new-license-id) }
            )
        )

        ;; Increment counter
        (var-set license-counter new-license-id)
        (ok new-license-id)
    )
)

;; Update license status (revoke, suspend, reactivate)
(define-public (update-license-status (license-id uint) (new-status (string-ascii 20)))
    (let
        (
            (license-data (map-get? licenses { license-id: license-id }))
            (issuer-info (map-get? authorized-issuers { issuer: tx-sender }))
        )
        ;; Check if sender is authorized issuer
        (asserts! (is-some issuer-info) err-owner-only)
        (asserts! (get authorized (unwrap-panic issuer-info)) err-owner-only)

        ;; Check if license exists
        (asserts! (is-some license-data) err-not-found)

        ;; Update status
        (ok (map-set licenses
            { license-id: license-id }
            (merge (unwrap-panic license-data) { status: new-status })
        ))
    )
)

;; Renew license with new expiry date
(define-public (renew-license (license-id uint) (new-expiry-date uint))
    (let
        (
            (license-data (map-get? licenses { license-id: license-id }))
            (issuer-info (map-get? authorized-issuers { issuer: tx-sender }))
        )
        ;; Check if sender is authorized issuer
        (asserts! (is-some issuer-info) err-owner-only)
        (asserts! (get authorized (unwrap-panic issuer-info)) err-owner-only)

        ;; Check if license exists
        (asserts! (is-some license-data) err-not-found)

        ;; Update expiry date and reactivate if needed
        (ok (map-set licenses
            { license-id: license-id }
            (merge (unwrap-panic license-data) { expiry-date: new-expiry-date, status: "active" })
        ))
    )
)

;; read only functions
;;

;; Get license details by license ID
(define-read-only (get-license (license-id uint))
    (ok (map-get? licenses { license-id: license-id }))
)

;; Get license by license number
(define-read-only (get-license-by-number (license-number (string-ascii 50)))
    (match (map-get? license-number-index { license-number: license-number })
        index-data (ok (map-get? licenses { license-id: (get license-id index-data) }))
        (ok none)
    )
)

;; Get all license IDs for a holder
(define-read-only (get-holder-licenses (holder principal))
    (ok (map-get? holder-licenses { holder: holder }))
)

;; Verify if a license is currently valid
(define-read-only (is-license-valid (license-id uint) (current-block-height uint))
    (match (map-get? licenses { license-id: license-id })
        license-data
            (ok (and
                (is-eq (get status license-data) "active")
                (>= (get expiry-date license-data) current-block-height)
            ))
        (ok false)
    )
)

;; Verify license by number
(define-read-only (verify-license-by-number (license-number (string-ascii 50)) (current-block-height uint))
    (match (map-get? license-number-index { license-number: license-number })
        index-data
            (match (map-get? licenses { license-id: (get license-id index-data) })
                license-data
                    (ok {
                        valid: (and
                            (is-eq (get status license-data) "active")
                            (>= (get expiry-date license-data) current-block-height)
                        ),
                        holder: (get holder license-data),
                        profession: (get profession license-data),
                        expiry-date: (get expiry-date license-data),
                        status: (get status license-data)
                    })
                (err err-not-found)
            )
        (err err-not-found)
    )
)

;; Check if an address is an authorized issuer
(define-read-only (is-authorized-issuer (issuer principal))
    (match (map-get? authorized-issuers { issuer: issuer })
        issuer-info (ok (get authorized issuer-info))
        (ok false)
    )
)

;; Get the total number of licenses registered
(define-read-only (get-license-count)
    (ok (var-get license-counter))
)

;; Verify license hash matches
(define-read-only (verify-license-hash (license-id uint) (verification-hash (buff 32)))
    (match (map-get? licenses { license-id: license-id })
        license-data
            (ok (is-eq (get verification-hash license-data) verification-hash))
        (ok false)
    )
)

;; private functions
;;

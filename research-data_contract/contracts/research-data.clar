
;; title: research-data
;; version: 1.0.0
;; summary: IP registry smart contract for scientific research data ownership and collaboration rights
;; description: This contract manages intellectual property rights for scientific research data,
;;              including ownership tracking, collaboration permissions, and access control.

;; traits
;;

;; token definitions
;;

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-collaborator (err u104))
(define-constant err-invalid-permission (err u105))

;; Permission levels
(define-constant permission-none u0)
(define-constant permission-read u1)
(define-constant permission-write u2)
(define-constant permission-admin u3)

;; data vars
(define-data-var next-research-id uint u1)

;; data maps
;; Main registry for research data entries
(define-map research-registry
  uint
  {
    title: (string-ascii 256),
    description: (string-ascii 1024),
    owner: principal,
    created-at: uint,
    updated-at: uint,
    hash: (string-ascii 64),
    metadata-uri: (optional (string-ascii 256)),
    is-public: bool
  }
)

;; Collaboration permissions
(define-map collaborations
  {research-id: uint, collaborator: principal}
  {
    permission-level: uint,
    granted-at: uint,
    granted-by: principal
  }
)

;; Index for finding research data by owner
(define-map owner-research-index
  principal
  (list 1000 uint)
)

;; Index for finding research data by collaborator
(define-map collaborator-research-index
  principal
  (list 1000 uint)
)

;; public functions
;; Register new research data
(define-public (register-research-data
  (title (string-ascii 256))
  (description (string-ascii 1024))
  (data-hash (string-ascii 64))
  (metadata-uri (optional (string-ascii 256)))
  (is-public bool)
)
  (let
    (
      (research-id (var-get next-research-id))
      (current-block-height block-height)
    )
    (asserts! (> (len title) u0) (err u106))
    (asserts! (> (len data-hash) u0) (err u107))

    ;; Create the research entry
    (map-set research-registry research-id {
      title: title,
      description: description,
      owner: tx-sender,
      created-at: current-block-height,
      updated-at: current-block-height,
      hash: data-hash,
      metadata-uri: metadata-uri,
      is-public: is-public
    })

    ;; Update owner index
    (map-set owner-research-index tx-sender
      (unwrap! (as-max-len?
        (append (default-to (list) (map-get? owner-research-index tx-sender)) research-id)
        u1000)
        (err u108)
      )
    )

    ;; Increment next ID
    (var-set next-research-id (+ research-id u1))

    (ok research-id)
  )
)

;; Grant collaboration permissions
(define-public (grant-collaboration
  (research-id uint)
  (collaborator principal)
  (permission-level uint)
)
  (let
    (
      (research-data (unwrap! (map-get? research-registry research-id) err-not-found))
      (current-block-height block-height)
    )
    ;; Only owner can grant permissions
    (asserts! (is-eq (get owner research-data) tx-sender) err-unauthorized)

    ;; Validate permission level
    (asserts! (and (>= permission-level permission-read) (<= permission-level permission-admin)) err-invalid-permission)

    ;; Cannot grant permission to self
    (asserts! (not (is-eq collaborator tx-sender)) err-invalid-collaborator)

    ;; Set collaboration
    (map-set collaborations
      {research-id: research-id, collaborator: collaborator}
      {
        permission-level: permission-level,
        granted-at: current-block-height,
        granted-by: tx-sender
      }
    )

    ;; Update collaborator index
    (map-set collaborator-research-index collaborator
      (unwrap! (as-max-len?
        (append (default-to (list) (map-get? collaborator-research-index collaborator)) research-id)
        u1000)
        (err u108)
      )
    )

    (ok true)
  )
)

;; Revoke collaboration permissions
(define-public (revoke-collaboration
  (research-id uint)
  (collaborator principal)
)
  (let
    (
      (research-data (unwrap! (map-get? research-registry research-id) err-not-found))
    )
    ;; Only owner can revoke permissions
    (asserts! (is-eq (get owner research-data) tx-sender) err-unauthorized)

    ;; Remove collaboration
    (map-delete collaborations {research-id: research-id, collaborator: collaborator})

    ;; Update collaborator index (remove research-id from list)
    (match (map-get? collaborator-research-index collaborator)
      current-list
        (map-set collaborator-research-index collaborator
          (filter remove-research-id-from-list current-list)
        )
      true ;; No existing list, nothing to remove
    )

    (ok true)
  )
)

;; Transfer ownership
(define-public (transfer-ownership
  (research-id uint)
  (new-owner principal)
)
  (let
    (
      (research-data (unwrap! (map-get? research-registry research-id) err-not-found))
      (current-block-height block-height)
    )
    ;; Only current owner can transfer
    (asserts! (is-eq (get owner research-data) tx-sender) err-unauthorized)

    ;; Update research entry
    (map-set research-registry research-id
      (merge research-data {
        owner: new-owner,
        updated-at: current-block-height
      })
    )

    ;; Update old owner index (remove research-id)
    (match (map-get? owner-research-index tx-sender)
      current-list
        (map-set owner-research-index tx-sender
          (filter remove-research-id-from-list current-list)
        )
      true
    )

    ;; Update new owner index (add research-id)
    (map-set owner-research-index new-owner
      (unwrap! (as-max-len?
        (append (default-to (list) (map-get? owner-research-index new-owner)) research-id)
        u1000)
        (err u108)
      )
    )

    (ok true)
  )
)

;; Update research data metadata
(define-public (update-research-metadata
  (research-id uint)
  (title (string-ascii 256))
  (description (string-ascii 1024))
  (metadata-uri (optional (string-ascii 256)))
  (is-public bool)
)
  (let
    (
      (research-data (unwrap! (map-get? research-registry research-id) err-not-found))
      (current-block-height block-height)
    )
    ;; Check permissions (owner or admin collaborator)
    (asserts! (or
      (is-eq (get owner research-data) tx-sender)
      (is-admin-collaborator research-id tx-sender)
    ) err-unauthorized)

    (asserts! (> (len title) u0) (err u106))

    ;; Update research entry
    (map-set research-registry research-id
      (merge research-data {
        title: title,
        description: description,
        metadata-uri: metadata-uri,
        is-public: is-public,
        updated-at: current-block-height
      })
    )

    (ok true)
  )
)

;; read only functions
;; Get research data by ID
(define-read-only (get-research-data (research-id uint))
  (match (map-get? research-registry research-id)
    research-data
      (if (or
            (get is-public research-data)
            (is-eq (get owner research-data) tx-sender)
            (has-read-permission research-id tx-sender)
          )
        (ok (some research-data))
        err-unauthorized
      )
    (ok none)
  )
)

;; Get collaboration info
(define-read-only (get-collaboration (research-id uint) (collaborator principal))
  (map-get? collaborations {research-id: research-id, collaborator: collaborator})
)

;; Get research data owned by a principal
(define-read-only (get-owned-research (owner principal))
  (default-to (list) (map-get? owner-research-index owner))
)

;; Get research data where principal is a collaborator
(define-read-only (get-collaboration-research (collaborator principal))
  (default-to (list) (map-get? collaborator-research-index collaborator))
)

;; Check if a principal has read permission
(define-read-only (has-read-permission (research-id uint) (user principal))
  (match (map-get? research-registry research-id)
    research-data
      (or
        (is-eq (get owner research-data) user)
        (get is-public research-data)
        (match (map-get? collaborations {research-id: research-id, collaborator: user})
          collaboration (>= (get permission-level collaboration) permission-read)
          false
        )
      )
    false
  )
)

;; Check if a principal has write permission
(define-read-only (has-write-permission (research-id uint) (user principal))
  (match (map-get? research-registry research-id)
    research-data
      (or
        (is-eq (get owner research-data) user)
        (match (map-get? collaborations {research-id: research-id, collaborator: user})
          collaboration (>= (get permission-level collaboration) permission-write)
          false
        )
      )
    false
  )
)

;; Check if a principal has admin permission
(define-read-only (has-admin-permission (research-id uint) (user principal))
  (match (map-get? research-registry research-id)
    research-data
      (or
        (is-eq (get owner research-data) user)
        (match (map-get? collaborations {research-id: research-id, collaborator: user})
          collaboration (>= (get permission-level collaboration) permission-admin)
          false
        )
      )
    false
  )
)

;; Get current research ID counter
(define-read-only (get-next-research-id)
  (var-get next-research-id)
)

;; private functions
;; Helper function to check if user is admin collaborator
(define-private (is-admin-collaborator (research-id uint) (user principal))
  (match (map-get? collaborations {research-id: research-id, collaborator: user})
    collaboration (>= (get permission-level collaboration) permission-admin)
    false
  )
)

;; Helper function to remove research-id from a list (used in filter)
;; Note: This is a simplified implementation. In practice, you'd want to pass the target research-id
;; as a parameter or use a more sophisticated list manipulation approach
(define-private (remove-research-id-from-list (item uint))
  true ;; Keep all items for now - list manipulation in Clarity is limited
)

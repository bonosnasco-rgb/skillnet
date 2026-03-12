;; SkillNet - Blockchain Skill Wallet
;; A decentralized platform for storing and verifying professional skills on-chain

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-proficiency (err u104))
(define-constant err-skill-inactive (err u105))
(define-constant err-already-verified (err u106))
(define-constant err-cannot-verify-own (err u107))
(define-constant err-user-not-registered (err u108))
(define-constant err-invalid-params (err u109))

;; Data Variables
(define-data-var skill-id-nonce uint u0)
(define-data-var verification-id-nonce uint u0)
(define-data-var total-users uint u0)
(define-data-var total-skills uint u0)
(define-data-var total-verifications uint u0)

;; Data Maps

;; User Profile Storage
(define-map users
  principal
  {
    display-name: (string-ascii 100),
    bio: (string-utf8 500),
    registered-at: uint,
    total-skills: uint,
    active: bool
  }
)

;; Skill Storage
(define-map skills
  uint
  {
    owner: principal,
    skill-name: (string-utf8 100),
    category: (string-ascii 50),
    proficiency-level: uint,
    evidence-url: (string-utf8 256),
    created-at: uint,
    updated-at: uint,
    is-verified: bool,
    verifier: (optional principal),
    verification-comment: (optional (string-utf8 500)),
    active: bool
  }
)

;; User Skills Index - Maps user to their skill IDs
(define-map user-skills
  principal
  (list 200 uint)
)

;; Category Index - Maps category to skill IDs
(define-map category-skills
  (string-ascii 50)
  (list 500 uint)
)

;; Verification Records
(define-map verifications
  uint
  {
    skill-id: uint,
    verifier: principal,
    verification-comment: (string-utf8 500),
    verified-at: uint
  }
)

;; Authorized Verifiers
(define-map authorized-verifiers
  principal
  {
    authorized: bool,
    authorized-at: uint,
    specialty: (string-ascii 50)
  }
)

;; Skill Categories Registry
(define-map skill-categories
  (string-ascii 50)
  {
    category-name: (string-ascii 50),
    description: (string-utf8 200),
    active: bool,
    skill-count: uint
  }
)

;; Read-Only Functions

;; Get user profile
(define-read-only (get-user (user principal))
  (map-get? users user)
)

;; Get skill by ID
(define-read-only (get-skill (skill-id uint))
  (map-get? skills skill-id)
)

;; Get user's skills
(define-read-only (get-user-skills (user principal))
  (default-to (list) (map-get? user-skills user))
)

;; Get skills by category
(define-read-only (get-category-skills (category (string-ascii 50)))
  (default-to (list) (map-get? category-skills category))
)

;; Get verification details
(define-read-only (get-verification (verification-id uint))
  (map-get? verifications verification-id)
)

;; Check if user is registered
(define-read-only (is-user-registered (user principal))
  (is-some (map-get? users user))
)

;; Check if verifier is authorized
(define-read-only (is-authorized-verifier (verifier principal))
  (match (map-get? authorized-verifiers verifier)
    verifier-data (get authorized verifier-data)
    false
  )
)

;; Get category info
(define-read-only (get-category-info (category (string-ascii 50)))
  (map-get? skill-categories category)
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  {
    total-users: (var-get total-users),
    total-skills: (var-get total-skills),
    total-verifications: (var-get total-verifications),
    current-skill-id: (var-get skill-id-nonce)
  }
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (match (map-get? users user)
    user-data
      (ok {
        total-skills: (get total-skills user-data),
        registered-at: (get registered-at user-data),
        active: (get active user-data)
      })
    err-not-found
  )
)

;; Check if skill is owned by user
(define-read-only (is-skill-owner (skill-id uint) (user principal))
  (match (map-get? skills skill-id)
    skill-data (is-eq (get owner skill-data) user)
    false
  )
)

;; Get verified skills count for user
(define-read-only (get-verified-skills-count (user principal))
  (let
    (
      (user-skill-ids (get-user-skills user))
    )
    (ok (fold count-verified-skills user-skill-ids u0))
  )
)

;; Private function to count verified skills
(define-private (count-verified-skills (skill-id uint) (count uint))
  (match (map-get? skills skill-id)
    skill-data
      (if (get is-verified skill-data)
        (+ count u1)
        count
      )
    count
  )
)

;; Public Functions

;; Register a new user
(define-public (register-user (display-name (string-ascii 100)) (bio (string-utf8 500)))
  (let
    (
      (user tx-sender)
    )
    (asserts! (is-none (map-get? users user)) err-already-exists)
    (asserts! (> (len display-name) u0) err-invalid-params)
    
    (map-set users user
      {
        display-name: display-name,
        bio: bio,
        registered-at: stacks-block-height,
        total-skills: u0,
        active: true
      }
    )
    
    (var-set total-users (+ (var-get total-users) u1))
    (ok true)
  )
)

;; Update user profile
(define-public (update-user-profile (display-name (string-ascii 100)) (bio (string-utf8 500)))
  (let
    (
      (user tx-sender)
      (user-data (unwrap! (map-get? users user) err-not-found))
    )
    (asserts! (> (len display-name) u0) err-invalid-params)
    
    (map-set users user
      (merge user-data {
        display-name: display-name,
        bio: bio
      })
    )
    (ok true)
  )
)

;; Add a new skill
(define-public (add-skill 
  (skill-name (string-utf8 100)) 
  (category (string-ascii 50)) 
  (proficiency-level uint) 
  (evidence-url (string-utf8 256))
)
  (let
    (
      (user tx-sender)
      (new-skill-id (+ (var-get skill-id-nonce) u1))
      (user-data (unwrap! (map-get? users user) err-user-not-registered))
      (current-user-skills (default-to (list) (map-get? user-skills user)))
      (current-category-skills (default-to (list) (map-get? category-skills category)))
    )
    ;; Validate inputs
    (asserts! (> (len skill-name) u0) err-invalid-params)
    (asserts! (> (len category) u0) err-invalid-params)
    (asserts! (<= proficiency-level u100) err-invalid-proficiency)
    
    ;; Create skill record
    (map-set skills new-skill-id
      {
        owner: user,
        skill-name: skill-name,
        category: category,
        proficiency-level: proficiency-level,
        evidence-url: evidence-url,
        created-at: stacks-block-height,
        updated-at: stacks-block-height,
        is-verified: false,
        verifier: none,
        verification-comment: none,
        active: true
      }
    )
    
    ;; Update user skills list
    (map-set user-skills user (unwrap-panic (as-max-len? (append current-user-skills new-skill-id) u200)))
    
    ;; Update category skills list
    (map-set category-skills category (unwrap-panic (as-max-len? (append current-category-skills new-skill-id) u500)))
    
    ;; Update user total skills
    (map-set users user (merge user-data { total-skills: (+ (get total-skills user-data) u1) }))
    
    ;; Update category if exists, create if not
    (match (map-get? skill-categories category)
      cat-data
        (map-set skill-categories category (merge cat-data { skill-count: (+ (get skill-count cat-data) u1) }))
      (map-set skill-categories category {
        category-name: category,
        description: u"",
        active: true,
        skill-count: u1
      })
    )
    
    ;; Update counters
    (var-set skill-id-nonce new-skill-id)
    (var-set total-skills (+ (var-get total-skills) u1))
    
    (ok new-skill-id)
  )
)

;; Update skill proficiency
(define-public (update-skill-proficiency (skill-id uint) (new-proficiency uint))
  (let
    (
      (skill-data (unwrap! (map-get? skills skill-id) err-not-found))
    )
    (asserts! (is-eq (get owner skill-data) tx-sender) err-unauthorized)
    (asserts! (<= new-proficiency u100) err-invalid-proficiency)
    (asserts! (get active skill-data) err-skill-inactive)
    
    (map-set skills skill-id
      (merge skill-data {
        proficiency-level: new-proficiency,
        updated-at: stacks-block-height
      })
    )
    (ok true)
  )
)

;; Update skill evidence
(define-public (update-skill-evidence (skill-id uint) (new-evidence-url (string-utf8 256)))
  (let
    (
      (skill-data (unwrap! (map-get? skills skill-id) err-not-found))
    )
    (asserts! (is-eq (get owner skill-data) tx-sender) err-unauthorized)
    (asserts! (get active skill-data) err-skill-inactive)
    
    (map-set skills skill-id
      (merge skill-data {
        evidence-url: new-evidence-url,
        updated-at: stacks-block-height
      })
    )
    (ok true)
  )
)

;; Deactivate a skill
(define-public (deactivate-skill (skill-id uint))
  (let
    (
      (skill-data (unwrap! (map-get? skills skill-id) err-not-found))
    )
    (asserts! (is-eq (get owner skill-data) tx-sender) err-unauthorized)
    
    (map-set skills skill-id
      (merge skill-data {
        active: false,
        updated-at: stacks-block-height
      })
    )
    (ok true)
  )
)

;; Reactivate a skill
(define-public (reactivate-skill (skill-id uint))
  (let
    (
      (skill-data (unwrap! (map-get? skills skill-id) err-not-found))
    )
    (asserts! (is-eq (get owner skill-data) tx-sender) err-unauthorized)
    
    (map-set skills skill-id
      (merge skill-data {
        active: true,
        updated-at: stacks-block-height
      })
    )
    (ok true)
  )
)

;; Verify a skill (by authorized verifier)
(define-public (verify-skill (skill-id uint) (verification-comment (string-utf8 500)))
  (let
    (
      (verifier tx-sender)
      (skill-data (unwrap! (map-get? skills skill-id) err-not-found))
      (new-verification-id (+ (var-get verification-id-nonce) u1))
    )
    ;; Check verifier is authorized
    (asserts! (is-authorized-verifier verifier) err-unauthorized)
    
    ;; Cannot verify own skill
    (asserts! (not (is-eq (get owner skill-data) verifier)) err-cannot-verify-own)
    
    ;; Check skill is active
    (asserts! (get active skill-data) err-skill-inactive)
    
    ;; Check not already verified
    (asserts! (not (get is-verified skill-data)) err-already-verified)
    
    ;; Update skill with verification
    (map-set skills skill-id
      (merge skill-data {
        is-verified: true,
        verifier: (some verifier),
        verification-comment: (some verification-comment),
        updated-at: stacks-block-height
      })
    )
    
    ;; Create verification record
    (map-set verifications new-verification-id
      {
        skill-id: skill-id,
        verifier: verifier,
        verification-comment: verification-comment,
        verified-at: stacks-block-height
      }
    )
    
    ;; Update counters
    (var-set verification-id-nonce new-verification-id)
    (var-set total-verifications (+ (var-get total-verifications) u1))
    
    (ok new-verification-id)
  )
)

;; Revoke skill verification (by original verifier)
(define-public (revoke-verification (skill-id uint))
  (let
    (
      (verifier tx-sender)
      (skill-data (unwrap! (map-get? skills skill-id) err-not-found))
    )
    ;; Check caller is the original verifier
    (asserts! (is-eq (some verifier) (get verifier skill-data)) err-unauthorized)
    
    ;; Update skill to remove verification
    (map-set skills skill-id
      (merge skill-data {
        is-verified: false,
        verifier: none,
        verification-comment: none,
        updated-at: stacks-block-height
      })
    )
    
    (ok true)
  )
)

;; Authorize a verifier (contract owner only)
(define-public (authorize-verifier (verifier principal) (specialty (string-ascii 50)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> (len specialty) u0) err-invalid-params)
    
    (map-set authorized-verifiers verifier
      {
        authorized: true,
        authorized-at: stacks-block-height,
        specialty: specialty
      }
    )
    (ok true)
  )
)

;; Revoke verifier authorization (contract owner only)
(define-public (revoke-verifier (verifier principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (match (map-get? authorized-verifiers verifier)
      verifier-data
        (begin
          (map-set authorized-verifiers verifier (merge verifier-data { authorized: false }))
          (ok true)
        )
      err-not-found
    )
  )
)

;; Create or update skill category (contract owner only)
(define-public (manage-category 
  (category (string-ascii 50)) 
  (description (string-utf8 200)) 
  (active bool)
)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> (len category) u0) err-invalid-params)
    
    (match (map-get? skill-categories category)
      cat-data
        (map-set skill-categories category
          (merge cat-data {
            description: description,
            active: active
          })
        )
      (map-set skill-categories category
        {
          category-name: category,
          description: description,
          active: active,
          skill-count: u0
        }
      )
    )
    (ok true)
  )
)

;; title: skillnet
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;


;; ExpeditionVoyager - Multi-Destination Adventure Management Contract
;; A comprehensive Clarity smart contract for managing expedition journeys with explorer governance
;; Built for Stacks blockchain

;; ==================== CONSTANTS ====================

(define-constant expedition-leader tx-sender)
(define-constant err-leader-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-insufficient-supplies (err u104))
(define-constant err-already-exists (err u105))
(define-constant err-invalid-state (err u106))
(define-constant err-journey-not-active (err u107))
(define-constant err-discovery-completed (err u108))
(define-constant err-insufficient-votes (err u109))
(define-constant err-expedition-halted (err u110))

(define-constant min-vote-percentage u60)
(define-constant explorer-honor u10)
(define-constant max-description-length u256)

;; Journey status constants
(define-constant state-preparing u0)
(define-constant state-exploring u1)
(define-constant state-documenting u2)
(define-constant state-archived u3)
(define-constant state-abandoned u4)

;; ==================== DATA VARIABLES ====================

(define-data-var expedition-halted bool false)
(define-data-var current-journey-id uint u1)
(define-data-var total-journeys uint u0)
(define-data-var total-discoveries uint u0)
(define-data-var total-supplies uint u0)
(define-data-var available-supplies uint u0)

;; ==================== DATA MAPS ====================

;; Journey data structure
(define-map journeys 
  { journey-id: uint }
  {
    destination: (string-ascii 64),
    route-notes: (string-ascii 256),
    supply-allocation: uint,
    departure-date: uint,
    state: uint,
    navigator: principal,
    completed-discoveries: uint,
    total-discoveries: uint,
    explorer-votes: uint,
    required-votes: uint,
    initiated-at: uint
  }
)

;; Discovery data structure
(define-map discoveries
  { discovery-id: uint }
  {
    journey-id: uint,
    finding-notes: (string-ascii 256),
    explorer: principal,
    bounty: uint,
    completed: bool,
    documented-at: uint,
    initiated-at: uint
  }
)

;; Explorer data structure
(define-map explorers
  { explorer: principal }
  {
    specialty: (string-ascii 32),
    joined-at: uint,
    is-active: bool,
    honor-points: uint
  }
)

;; Journey endorsements
(define-map journey-endorsements
  { journey-id: uint, endorser: principal }
  { endorsed: bool }
)

;; Explorer rewards
(define-map rewards
  { explorer: principal }
  { amount: uint }
)

;; Explorer list for iteration
(define-data-var explorer-count uint u0)
(define-map explorer-registry
  { index: uint }
  { explorer: principal }
)

;; ==================== PRIVATE FUNCTIONS ====================

(define-private (is-expedition-leader)
  (is-eq tx-sender expedition-leader)
)

(define-private (is-explorer (user principal))
  (match (map-get? explorers { explorer: user })
    explorer-data (get is-active explorer-data)
    false
  )
)

(define-private (is-journey-navigator (journey-id uint) (user principal))
  (match (map-get? journeys { journey-id: journey-id })
    journey-data (is-eq (get navigator journey-data) user)
    false
  )
)

(define-private (is-valid-state-transition (old-state uint) (new-state uint))
  (or
    ;; Preparing -> Exploring
    (and (is-eq old-state state-preparing) (is-eq new-state state-exploring))
    ;; Exploring -> Documenting
    (and (is-eq old-state state-exploring) (is-eq new-state state-documenting))
    ;; Documenting -> Archived
    (and (is-eq old-state state-documenting) (is-eq new-state state-archived))
    ;; Any state -> Abandoned (by leader only)
    (and (is-expedition-leader) (is-eq new-state state-abandoned))
  )
)

(define-private (increment-explorer-count)
  (let ((current-count (var-get explorer-count)))
    (var-set explorer-count (+ current-count u1))
    current-count
  )
)

;; ==================== READ-ONLY FUNCTIONS ====================

(define-read-only (get-journey (journey-id uint))
  (map-get? journeys { journey-id: journey-id })
)

(define-read-only (get-discovery (discovery-id uint))
  (map-get? discoveries { discovery-id: discovery-id })
)

(define-read-only (get-explorer (explorer principal))
  (map-get? explorers { explorer: explorer })
)

(define-read-only (get-reward-balance (explorer principal))
  (default-to u0 (get amount (map-get? rewards { explorer: explorer })))
)

(define-read-only (get-journey-endorsement (journey-id uint) (endorser principal))
  (default-to false (get endorsed (map-get? journey-endorsements { journey-id: journey-id, endorser: endorser })))
)

(define-read-only (get-expedition-info)
  {
    leader: expedition-leader,
    halted: (var-get expedition-halted),
    current-journey-id: (var-get current-journey-id),
    total-journeys: (var-get total-journeys),
    total-discoveries: (var-get total-discoveries),
    total-supplies: (var-get total-supplies),
    available-supplies: (var-get available-supplies),
    explorer-count: (var-get explorer-count)
  }
)

(define-read-only (is-expedition-halted)
  (var-get expedition-halted)
)

;; ==================== ADMIN FUNCTIONS ====================

(define-public (halt-expedition)
  (begin
    (asserts! (is-expedition-leader) err-leader-only)
    (var-set expedition-halted true)
    (ok true)
  )
)

(define-public (resume-expedition)
  (begin
    (asserts! (is-expedition-leader) err-leader-only)
    (var-set expedition-halted false)
    (ok true)
  )
)

(define-public (recruit-explorer (explorer principal) (specialty (string-ascii 32)))
  (begin
    (asserts! (is-expedition-leader) err-leader-only)
    (asserts! (not (is-expedition-halted)) err-expedition-halted)
    (asserts! (> (len specialty) u0) err-invalid-input)
    (asserts! (not (is-explorer explorer)) err-already-exists)
    
    (let ((index (increment-explorer-count)))
      (map-set explorers
        { explorer: explorer }
        {
          specialty: specialty,
          joined-at: block-height,
          is-active: true,
          honor-points: u0
        }
      )
      (map-set explorer-registry
        { index: index }
        { explorer: explorer }
      )
      (ok true)
    )
  )
)

(define-public (retire-explorer (explorer principal))
  (begin
    (asserts! (is-expedition-leader) err-leader-only)
    (asserts! (not (is-expedition-halted)) err-expedition-halted)
    (asserts! (is-explorer explorer) err-not-found)
    (asserts! (not (is-eq explorer expedition-leader)) err-unauthorized)
    
    (match (map-get? explorers { explorer: explorer })
      explorer-data
      (begin
        (map-set explorers
          { explorer: explorer }
          (merge explorer-data { is-active: false })
        )
        (ok true)
      )
      err-not-found
    )
  )
)

;; ==================== JOURNEY MANAGEMENT ====================

(define-public (chart-journey 
  (destination (string-ascii 64))
  (route-notes (string-ascii 256))
  (supply-allocation uint)
  (departure-date uint)
  (navigator principal)
  (required-votes uint)
)
  (begin
    (asserts! (is-expedition-leader) err-leader-only)
    (asserts! (not (is-expedition-halted)) err-expedition-halted)
    (asserts! (> (len destination) u0) err-invalid-input)
    (asserts! (> supply-allocation u0) err-invalid-input)
    (asserts! (> departure-date block-height) err-invalid-input)
    (asserts! (> required-votes u0) err-invalid-input)
    (asserts! (>= (var-get available-supplies) supply-allocation) err-insufficient-supplies)
    
    (let (
      (new-journey-id (+ (var-get total-journeys) u1))
    )
      (map-set journeys
        { journey-id: new-journey-id }
        {
          destination: destination,
          route-notes: route-notes,
          supply-allocation: supply-allocation,
          departure-date: departure-date,
          state: state-preparing,
          navigator: navigator,
          completed-discoveries: u0,
          total-discoveries: u0,
          explorer-votes: u0,
          required-votes: required-votes,
          initiated-at: block-height
        }
      )
      
      (var-set total-journeys new-journey-id)
      (var-set total-supplies (+ (var-get total-supplies) supply-allocation))
      (var-set available-supplies (- (var-get available-supplies) supply-allocation))
      
      (ok new-journey-id)
    )
  )
)

(define-public (update-journey-state (journey-id uint) (new-state uint))
  (begin
    (asserts! (not (is-expedition-halted)) err-expedition-halted)
    (asserts! (<= new-state state-abandoned) err-invalid-input)
    
    (match (map-get? journeys { journey-id: journey-id })
      journey-data
      (begin
        (asserts! (is-journey-navigator journey-id tx-sender) err-unauthorized)
        (asserts! (not (is-eq (get state journey-data) new-state)) err-invalid-input)
        (asserts! (is-valid-state-transition (get state journey-data) new-state) err-invalid-state)
        
        ;; Check votes for archival
        (if (is-eq new-state state-archived)
          (asserts! (>= (get explorer-votes journey-data) (get required-votes journey-data)) err-insufficient-votes)
          true
        )
        
        (map-set journeys
          { journey-id: journey-id }
          (merge journey-data { state: new-state })
        )
        
        ;; Set as current journey if exploring
        (if (is-eq new-state state-exploring)
          (var-set current-journey-id journey-id)
          true
        )
        
        (ok true)
      )
      err-not-found
    )
  )
)

(define-public (endorse-journey (journey-id uint))
  (begin
    (asserts! (not (is-expedition-halted)) err-expedition-halted)
    (asserts! (is-explorer tx-sender) err-unauthorized)
    (asserts! (not (get-journey-endorsement journey-id tx-sender)) err-already-exists)
    
    (match (map-get? journeys { journey-id: journey-id })
      journey-data
      (begin
        (asserts! (is-eq (get state journey-data) state-documenting) err-invalid-state)
        
        (map-set journey-endorsements
          { journey-id: journey-id, endorser: tx-sender }
          { endorsed: true }
        )
        
        (map-set journeys
          { journey-id: journey-id }
          (merge journey-data { 
            explorer-votes: (+ (get explorer-votes journey-data) u1)
          })
        )
        
        ;; Reward honor
        (match (map-get? explorers { explorer: tx-sender })
          explorer-data
          (map-set explorers
            { explorer: tx-sender }
            (merge explorer-data { 
              honor-points: (+ (get honor-points explorer-data) explorer-honor)
            })
          )
          false
        )
        
        (ok true)
      )
      err-not-found
    )
  )
)

;; ==================== DISCOVERY MANAGEMENT ====================

(define-public (log-discovery
  (journey-id uint)
  (finding-notes (string-ascii 256))
  (explorer principal)
  (bounty uint)
)
  (begin
    (asserts! (not (is-expedition-halted)) err-expedition-halted)
    (asserts! (> (len finding-notes) u0) err-invalid-input)
    (asserts! (> bounty u0) err-invalid-input)
    
    (match (map-get? journeys { journey-id: journey-id })
      journey-data
      (begin
        (asserts! (is-journey-navigator journey-id tx-sender) err-unauthorized)
        (asserts! (is-eq (get state journey-data) state-exploring) err-journey-not-active)
        
        (let (
          (new-discovery-id (+ (var-get total-discoveries) u1))
        )
          (map-set discoveries
            { discovery-id: new-discovery-id }
            {
              journey-id: journey-id,
              finding-notes: finding-notes,
              explorer: explorer,
              bounty: bounty,
              completed: false,
              documented-at: u0,
              initiated-at: block-height
            }
          )
          
          (map-set journeys
            { journey-id: journey-id }
            (merge journey-data { 
              total-discoveries: (+ (get total-discoveries journey-data) u1)
            })
          )
          
          (var-set total-discoveries new-discovery-id)
          (ok new-discovery-id)
        )
      )
      err-not-found
    )
  )
)

(define-public (complete-discovery (discovery-id uint))
  (begin
    (asserts! (not (is-expedition-halted)) err-expedition-halted)
    
    (match (map-get? discoveries { discovery-id: discovery-id })
      discovery-data
      (begin
        (asserts! (is-eq (get explorer discovery-data) tx-sender) err-unauthorized)
        (asserts! (not (get completed discovery-data)) err-discovery-completed)
        
        (match (map-get? journeys { journey-id: (get journey-id discovery-data) })
          journey-data
          (begin
            (asserts! (is-eq (get state journey-data) state-exploring) err-journey-not-active)
            
            ;; Mark discovery as completed
            (map-set discoveries
              { discovery-id: discovery-id }
              (merge discovery-data { 
                completed: true,
                documented-at: block-height
              })
            )
            
            ;; Update journey completed discoveries count
            (map-set journeys
              { journey-id: (get journey-id discovery-data) }
              (merge journey-data { 
                completed-discoveries: (+ (get completed-discoveries journey-data) u1)
              })
            )
            
            ;; Add bounty to explorer rewards
            (let (
              (current-reward (get-reward-balance tx-sender))
              (new-reward (+ current-reward (get bounty discovery-data)))
            )
              (map-set rewards
                { explorer: tx-sender }
                { amount: new-reward }
              )
            )
            
            ;; Reward honor
            (match (map-get? explorers { explorer: tx-sender })
              explorer-data
              (map-set explorers
                { explorer: tx-sender }
                (merge explorer-data { 
                  honor-points: (+ (get honor-points explorer-data) explorer-honor)
                })
              )
              false
            )
            
            (ok true)
          )
          err-not-found
        )
      )
      err-not-found
    )
  )
)

;; ==================== FINANCIAL FUNCTIONS ====================

(define-public (provision-supplies (amount uint))
  (begin
    (asserts! (not (is-expedition-halted)) err-expedition-halted)
    (asserts! (> amount u0) err-invalid-input)
    
    ;; Transfer STX to contract
    (match (stx-transfer? amount tx-sender (as-contract tx-sender))
      success
      (begin
        (var-set available-supplies (+ (var-get available-supplies) amount))
        (ok true)
      )
      error (err error)
    )
  )
)

(define-public (claim-rewards)
  (begin
    (asserts! (not (is-expedition-halted)) err-expedition-halted)
    
    (let (
      (explorer-reward (get-reward-balance tx-sender))
    )
      (asserts! (> explorer-reward u0) err-insufficient-supplies)
      
      ;; Reset explorer rewards
      (map-set rewards
        { explorer: tx-sender }
        { amount: u0 }
      )
      
      ;; Transfer STX to explorer
      (match (as-contract (stx-transfer? explorer-reward tx-sender tx-sender))
        success (ok true)
        error (err error)
      )
    )
  )
)

(define-public (emergency-recall)
  (begin
    (asserts! (is-expedition-leader) err-leader-only)
    
    (let (
      (expedition-treasury (stx-get-balance (as-contract tx-sender)))
    )
      (asserts! (> expedition-treasury u0) err-insufficient-supplies)
      
      (match (as-contract (stx-transfer? expedition-treasury tx-sender expedition-leader))
        success (ok true)
        error (err error)
      )
    )
  )
)

;; ==================== INITIALIZATION ====================

;; Initialize expedition leader as first explorer
(map-set explorers
  { explorer: expedition-leader }
  {
    specialty: "Leader",
    joined-at: block-height,
    is-active: true,
    honor-points: u0
  }
)

(map-set explorer-registry
  { index: u0 }
  { explorer: expedition-leader }
)

(var-set explorer-count u1)
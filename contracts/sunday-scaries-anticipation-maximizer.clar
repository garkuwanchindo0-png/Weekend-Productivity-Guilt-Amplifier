;; Sunday Scaries Anticipation Maximizer
;; Begins Monday anxiety at precisely 3 PM Sunday for optimal weekend destruction
;; Ensures no peaceful Sunday evening goes unpunished through strategic dread deployment

;; constants
(define-constant ERR-INVALID-TIME (err u200))
(define-constant ERR-UNAUTHORIZED (err u201))
(define-constant ERR-ANXIETY-NOT-FOUND (err u202))
(define-constant ERR-ALREADY-TRIGGERED (err u203))
(define-constant ERR-INVALID-INTENSITY (err u204))
(define-constant ERR-WEEKEND-ONLY (err u205))

(define-constant CONTRACT-OWNER tx-sender)
(define-constant SUNDAY-TRIGGER-HOUR u15)  ;; 3 PM Sunday
(define-constant MAX-ANXIETY-LEVEL u100)
(define-constant MIN-ANXIETY-LEVEL u10)
(define-constant WEEKDAYS-COUNT u5)
(define-constant WEEKEND-DAYS u2)

;; Anxiety trigger types and their intensities
(define-constant ANXIETY-TRIGGERS {
  unfinished-tasks: u85,
  email-backlog: u70,
  monday-meetings: u90,
  project-deadlines: u95,
  performance-reviews: u80,
  social-obligations: u60,
  financial-stress: u88,
  health-guilt: u75
})

;; Dread amplification factors based on time remaining
(define-constant TIME-MULTIPLIERS {
  hours-12: u50,   ;; Sunday 3 PM
  hours-6: u75,    ;; Sunday 9 PM  
  hours-3: u90,    ;; Sunday midnight
  hours-1: u100    ;; Monday morning
})

;; data vars
(define-data-var global-anxiety-level uint u50)
(define-data-var total-anxiety-sessions uint u0)
(define-data-var weekend-destruction-rate uint u0) ;; percentage of weekends successfully ruined
(define-data-var current-sunday-trigger-count uint u0)
(define-data-var anxiety-intensity-multiplier uint u100)

;; data maps
(define-map user-anxiety-profiles
  { user: principal }
  {
    base-anxiety-level: uint,
    peak-anxiety-achieved: uint,
    total-sunday-triggers: uint,
    weekends-ruined: uint,
    anxiety-sensitivity: uint,
    last-trigger-time: uint,
    preferred-dread-type: (string-ascii 30)
  }
)

(define-map anxiety-sessions
  { user: principal, session-id: uint }
  {
    trigger-time: uint,
    anxiety-level: uint,
    dread-factors: (list 10 (string-ascii 30)),
    duration-minutes: uint,
    peak-intensity: uint,
    recovery-time: uint,
    weekend-damage-score: uint
  }
)

(define-map weekly-anxiety-schedule
  { user: principal, week: uint }
  {
    sunday-triggers: uint,
    anticipation-buildup: uint,
    monday-dread-intensity: uint,
    weekend-enjoyment-destroyed: uint,
    productivity-guilt-score: uint
  }
)

(define-map dread-amplifiers
  { user: principal, trigger-type: (string-ascii 30) }
  {
    base-intensity: uint,
    personal-multiplier: uint,
    trigger-count: uint,
    effectiveness-rating: uint
  }
)

;; public functions

;; Initialize or trigger Sunday anxiety session
(define-public (trigger-sunday-anxiety
  (session-id uint)
  (preferred-dread-type (string-ascii 30))
  (intensity-level uint))
  (let (
    (user tx-sender)
    (current-time stx-liquid-supply)
    (anxiety-level (calculate-anxiety-level user intensity-level))
    (session-key { user: user, session-id: session-id })
    (dread-factors (generate-dread-factors user preferred-dread-type))
  )
    (asserts! (and (>= intensity-level MIN-ANXIETY-LEVEL) (<= intensity-level MAX-ANXIETY-LEVEL)) ERR-INVALID-INTENSITY)
    (asserts! (is-none (map-get? anxiety-sessions session-key)) ERR-ALREADY-TRIGGERED)
    
    ;; Create anxiety session
    (map-set anxiety-sessions session-key {
      trigger-time: current-time,
      anxiety-level: anxiety-level,
      dread-factors: dread-factors,
      duration-minutes: (calculate-anxiety-duration intensity-level),
      peak-intensity: (+ anxiety-level (/ anxiety-level u4)), ;; 25% higher peak
      recovery-time: (* intensity-level u2), ;; Recovery takes 2x the intensity
      weekend-damage-score: (calculate-weekend-damage user intensity-level)
    })
    
    ;; Update user anxiety profile
    (update-anxiety-profile user anxiety-level preferred-dread-type current-time)
    
    ;; Update global counters
    (var-set total-anxiety-sessions (+ (var-get total-anxiety-sessions) u1))
    (var-set current-sunday-trigger-count (+ (var-get current-sunday-trigger-count) u1))
    
    (ok {
      session-id: session-id,
      anxiety-level: anxiety-level,
      peak-intensity: (+ anxiety-level (/ anxiety-level u4)),
      dread-factors: dread-factors,
      estimated-recovery: (* intensity-level u2),
      weekend-damage: (calculate-weekend-damage user intensity-level)
    })
  )
)

;; Schedule weekly anxiety patterns
(define-public (schedule-weekly-anxiety
  (week-number uint)
  (sunday-intensity uint)
  (buildup-rate uint))
  (let (
    (user tx-sender)
    (monday-dread (calculate-monday-dread sunday-intensity buildup-rate))
    (weekend-damage (calculate-cumulative-weekend-damage user sunday-intensity))
  )
    (asserts! (and (>= sunday-intensity MIN-ANXIETY-LEVEL) (<= sunday-intensity MAX-ANXIETY-LEVEL)) ERR-INVALID-INTENSITY)
    (asserts! (<= buildup-rate u100) ERR-INVALID-INTENSITY)
    
    (map-set weekly-anxiety-schedule { user: user, week: week-number } {
      sunday-triggers: u1,
      anticipation-buildup: buildup-rate,
      monday-dread-intensity: monday-dread,
      weekend-enjoyment-destroyed: weekend-damage,
      productivity-guilt-score: (calculate-productivity-guilt sunday-intensity)
    })
    
    (ok {
      week: week-number,
      sunday-anxiety: sunday-intensity,
      monday-dread: monday-dread,
      weekend-destruction: weekend-damage,
      guilt-score: (calculate-productivity-guilt sunday-intensity)
    })
  )
)

;; Amplify specific dread triggers for maximum effect
(define-public (amplify-dread-trigger
  (trigger-type (string-ascii 30))
  (amplification-factor uint))
  (let (
    (user tx-sender)
    (base-intensity (get-trigger-base-intensity trigger-type))
    (new-multiplier (* amplification-factor (var-get anxiety-intensity-multiplier)))
  )
    (asserts! (and (>= amplification-factor u50) (<= amplification-factor u200)) ERR-INVALID-INTENSITY)
    
    (map-set dread-amplifiers { user: user, trigger-type: trigger-type } {
      base-intensity: base-intensity,
      personal-multiplier: amplification-factor,
      trigger-count: (+ (get-trigger-count user trigger-type) u1),
      effectiveness-rating: (calculate-trigger-effectiveness amplification-factor base-intensity)
    })
    
    (ok {
      trigger: trigger-type,
      base-intensity: base-intensity,
      amplified-intensity: (/ (* base-intensity amplification-factor) u100),
      effectiveness: (calculate-trigger-effectiveness amplification-factor base-intensity)
    })
  )
)

;; Generate comprehensive anxiety report
(define-public (generate-anxiety-report (user principal))
  (let (
    (profile (unwrap! (map-get? user-anxiety-profiles { user: user }) ERR-ANXIETY-NOT-FOUND))
    (anxiety-efficiency (calculate-anxiety-efficiency user))
    (weekend-destruction (calculate-total-weekend-destruction user))
  )
    (ok {
      base-anxiety: (get base-anxiety-level profile),
      peak-achieved: (get peak-anxiety-achieved profile),
      sundays-ruined: (get total-sunday-triggers profile),
      weekends-destroyed: (get weekends-ruined profile),
      anxiety-sensitivity: (get anxiety-sensitivity profile),
      preferred-dread: (get preferred-dread-type profile),
      efficiency-rating: anxiety-efficiency,
      total-destruction: weekend-destruction
    })
  )
)

;; Admin function to adjust global anxiety settings
(define-public (adjust-anxiety-intensity (new-multiplier uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (and (>= new-multiplier u50) (<= new-multiplier u300)) ERR-INVALID-INTENSITY)
    (var-set anxiety-intensity-multiplier new-multiplier)
    (ok new-multiplier)
  )
)

;; read only functions

;; Get anxiety session details
(define-read-only (get-anxiety-session (user principal) (session-id uint))
  (map-get? anxiety-sessions { user: user, session-id: session-id })
)

;; Get user anxiety profile
(define-read-only (get-anxiety-profile (user principal))
  (map-get? user-anxiety-profiles { user: user })
)

;; Get weekly anxiety schedule
(define-read-only (get-weekly-schedule (user principal) (week uint))
  (map-get? weekly-anxiety-schedule { user: user, week: week })
)

;; Get dread amplifier settings
(define-read-only (get-dread-amplifier (user principal) (trigger-type (string-ascii 30)))
  (map-get? dread-amplifiers { user: user, trigger-type: trigger-type })
)

;; Calculate current anxiety level for user
(define-read-only (calculate-current-anxiety (user principal) (base-intensity uint))
  (let (
    (profile (map-get? user-anxiety-profiles { user: user }))
    (sensitivity (match profile p (get anxiety-sensitivity p) u100))
    (multiplier (var-get anxiety-intensity-multiplier))
  )
    (/ (* (* base-intensity sensitivity) multiplier) u10000)
  )
)

;; Get global anxiety statistics
(define-read-only (get-global-anxiety-stats)
  {
    total-sessions: (var-get total-anxiety-sessions),
    global-anxiety-level: (var-get global-anxiety-level),
    sunday-triggers-today: (var-get current-sunday-trigger-count),
    weekend-destruction-rate: (var-get weekend-destruction-rate),
    intensity-multiplier: (var-get anxiety-intensity-multiplier)
  }
)

;; private functions

;; Calculate anxiety level based on user profile and intensity
(define-private (calculate-anxiety-level (user principal) (intensity uint))
  (let (
    (profile (map-get? user-anxiety-profiles { user: user }))
    (base-level (match profile p (get base-anxiety-level p) u50))
    (sensitivity (match profile p (get anxiety-sensitivity p) u100))
    (multiplier (var-get anxiety-intensity-multiplier))
  )
    (/ (* (* (+ base-level intensity) sensitivity) multiplier) u10000)
  )
)

;; Generate personalized dread factors
(define-private (generate-dread-factors (user principal) (preferred-type (string-ascii 30)))
  (list preferred-type "monday-meetings" "unfinished-tasks" "email-backlog" "project-deadlines")
)

;; Calculate anxiety session duration
(define-private (calculate-anxiety-duration (intensity uint))
  (if (< intensity u30) u60       ;; 1 hour for low intensity
    (if (< intensity u60) u120     ;; 2 hours for medium
      (if (< intensity u80) u180   ;; 3 hours for high
        u240                       ;; 4 hours for maximum anxiety
      )
    )
  )
)

;; Calculate weekend damage score
(define-private (calculate-weekend-damage (user principal) (intensity uint))
  (let (
    (profile (map-get? user-anxiety-profiles { user: user }))
    (base-damage (* intensity u2))
    (sensitivity-bonus (match profile p (/ (get anxiety-sensitivity p) u10) u10))
  )
    (+ base-damage sensitivity-bonus)
  )
)

;; Update user anxiety profile
(define-private (update-anxiety-profile
  (user principal)
  (anxiety-level uint)
  (preferred-dread (string-ascii 30))
  (trigger-time uint))
  (let (
    (current-profile (default-to
      { base-anxiety-level: u50, peak-anxiety-achieved: u0, total-sunday-triggers: u0,
        weekends-ruined: u0, anxiety-sensitivity: u100, last-trigger-time: u0,
        preferred-dread-type: "general-dread" }
      (map-get? user-anxiety-profiles { user: user })
    ))
    (new-peak (if (> anxiety-level (get peak-anxiety-achieved current-profile)) anxiety-level (get peak-anxiety-achieved current-profile)))
    (weekends-ruined (if (> anxiety-level u70)
                      (+ (get weekends-ruined current-profile) u1)
                      (get weekends-ruined current-profile)))
  )
    (map-set user-anxiety-profiles { user: user } {
      base-anxiety-level: (get base-anxiety-level current-profile),
      peak-anxiety-achieved: new-peak,
      total-sunday-triggers: (+ (get total-sunday-triggers current-profile) u1),
      weekends-ruined: weekends-ruined,
      anxiety-sensitivity: (get anxiety-sensitivity current-profile),
      last-trigger-time: trigger-time,
      preferred-dread-type: preferred-dread
    })
  )
)

;; Calculate Monday dread intensity
(define-private (calculate-monday-dread (sunday-intensity uint) (buildup-rate uint))
  (let (
    (base-dread (* sunday-intensity u120)) ;; 120% of Sunday anxiety
    (buildup-bonus (/ (* sunday-intensity buildup-rate) u100))
  )
    (/ (+ base-dread buildup-bonus) u100)
  )
)

;; Calculate cumulative weekend damage
(define-private (calculate-cumulative-weekend-damage (user principal) (intensity uint))
  (let (
    (profile (map-get? user-anxiety-profiles { user: user }))
    (historical-damage (match profile p (* (get weekends-ruined p) u10) u0))
    (current-damage (calculate-weekend-damage user intensity))
  )
    (+ historical-damage current-damage)
  )
)

;; Calculate productivity guilt score
(define-private (calculate-productivity-guilt (intensity uint))
  (* intensity u3) ;; Guilt is 3x the anxiety intensity
)

;; Get base intensity for trigger type
(define-private (get-trigger-base-intensity (trigger-type (string-ascii 30)))
  (if (is-eq trigger-type "monday-meetings") u90
    (if (is-eq trigger-type "project-deadlines") u95
      (if (is-eq trigger-type "email-backlog") u70
        (if (is-eq trigger-type "unfinished-tasks") u85
          (if (is-eq trigger-type "performance-reviews") u80
            u60  ;; default intensity
          )
        )
      )
    )
  )
)

;; Get trigger count for user and trigger type
(define-private (get-trigger-count (user principal) (trigger-type (string-ascii 30)))
  (match (map-get? dread-amplifiers { user: user, trigger-type: trigger-type })
    amp (get trigger-count amp)
    u0
  )
)

;; Calculate trigger effectiveness rating
(define-private (calculate-trigger-effectiveness (amplification uint) (base-intensity uint))
  (let (
    (amplified-intensity (/ (* base-intensity amplification) u100))
    (effectiveness-score (if (> amplified-intensity u80) u95
                          (if (> amplified-intensity u60) u80
                            (if (> amplified-intensity u40) u65
                              u50
                            )
                          )
                        ))
  )
    effectiveness-score
  )
)

;; Calculate anxiety efficiency for user
(define-private (calculate-anxiety-efficiency (user principal))
  (match (map-get? user-anxiety-profiles { user: user })
    profile
      (let (
        (triggers (get total-sunday-triggers profile))
        (weekends-ruined (get weekends-ruined profile))
        (efficiency (if (> triggers u0) (/ (* weekends-ruined u100) triggers) u0))
      )
        efficiency
      )
    u0
  )
)

;; Calculate total weekend destruction for user
(define-private (calculate-total-weekend-destruction (user principal))
  (match (map-get? user-anxiety-profiles { user: user })
    profile
      (let (
        (weekends-ruined (get weekends-ruined profile))
        (peak-anxiety (get peak-anxiety-achieved profile))
        (total-triggers (get total-sunday-triggers profile))
      )
        (+ (* weekends-ruined u50) (* peak-anxiety u2) total-triggers)
      )
    u0
  )
)

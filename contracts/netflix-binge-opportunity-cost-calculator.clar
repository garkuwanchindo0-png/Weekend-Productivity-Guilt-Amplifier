;; Netflix Binge Opportunity Cost Calculator
;; Quantifies how many skills you could have learned during those 6 hours of reality TV
;; Transforms entertainment consumption into measurable opportunity cost metrics

;; constants
(define-constant ERR-INVALID-DURATION (err u100))
(define-constant ERR-UNAUTHORIZED (err u101))
(define-constant ERR-SESSION-NOT-FOUND (err u102))
(define-constant ERR-INVALID-SKILL-TYPE (err u103))
(define-constant ERR-ALREADY-EXISTS (err u104))

(define-constant CONTRACT-OWNER tx-sender)
(define-constant MINUTES-PER-HOUR u60)
(define-constant BASIC-SKILL-MINUTES u30)
(define-constant INTERMEDIATE-SKILL-MINUTES u90)
(define-constant ADVANCED-SKILL-MINUTES u180)
(define-constant EXPERT-SKILL-MINUTES u360)

;; Skill learning rates (minutes required per skill level)
(define-constant SKILL-RATES {
  language: u45,
  programming: u90,
  cooking: u30,
  fitness: u60,
  music: u120,
  art: u75,
  writing: u40,
  reading: u25
})

;; data vars
(define-data-var total-sessions uint u0)
(define-data-var total-wasted-hours uint u0)
(define-data-var guilt-multiplier uint u100) ;; percentage multiplier for guilt calculation

;; data maps
(define-map viewing-sessions
  { user: principal, session-id: uint }
  {
    start-time: uint,
    duration-minutes: uint,
    content-type: (string-ascii 50),
    guilt-score: uint,
    opportunity-cost: uint,
    timestamp: uint
  }
)

(define-map user-stats
  { user: principal }
  {
    total-sessions: uint,
    total-minutes-wasted: uint,
    total-guilt-accumulated: uint,
    skills-could-have-learned: uint,
    productivity-shame-score: uint
  }
)

(define-map skill-opportunities
  { user: principal, skill: (string-ascii 20) }
  {
    potential-hours: uint,
    proficiency-could-achieve: uint,
    guilt-per-session: uint
  }
)

;; public functions

;; Record a new viewing session
(define-public (record-viewing-session
  (duration-minutes uint)
  (content-type (string-ascii 50))
  (session-id uint))
  (let (
    (user tx-sender)
    (current-time stx-liquid-supply)
    (opportunity-cost (calculate-opportunity-cost duration-minutes))
    (guilt-score (calculate-guilt-score duration-minutes content-type))
    (session-key { user: user, session-id: session-id })
  )
    (asserts! (> duration-minutes u0) ERR-INVALID-DURATION)
    (asserts! (is-none (map-get? viewing-sessions session-key)) ERR-ALREADY-EXISTS)
    
    ;; Store session data
    (map-set viewing-sessions session-key {
      start-time: current-time,
      duration-minutes: duration-minutes,
      content-type: content-type,
      guilt-score: guilt-score,
      opportunity-cost: opportunity-cost,
      timestamp: current-time
    })
    
    ;; Update user statistics
    (update-user-stats user duration-minutes guilt-score)
    
    ;; Update global counters
    (var-set total-sessions (+ (var-get total-sessions) u1))
    (var-set total-wasted-hours (+ (var-get total-wasted-hours) (/ duration-minutes MINUTES-PER-HOUR)))
    
    (ok {
      session-id: session-id,
      guilt-score: guilt-score,
      opportunity-cost: opportunity-cost,
      skills-missed: (calculate-skills-missed duration-minutes)
    })
  )
)

;; Calculate potential skill learning for a given duration
(define-public (analyze-skill-potential
  (duration-minutes uint)
  (preferred-skill (string-ascii 20)))
  (let (
    (user tx-sender)
    (skill-rate (get-skill-rate preferred-skill))
    (potential-progress (if (> skill-rate u0) (/ duration-minutes skill-rate) u0))
    (guilt-multiplier-val (var-get guilt-multiplier))
  )
    (asserts! (> duration-minutes u0) ERR-INVALID-DURATION)
    
    ;; Store skill opportunity analysis
    (map-set skill-opportunities { user: user, skill: preferred-skill } {
      potential-hours: (/ duration-minutes MINUTES-PER-HOUR),
      proficiency-could-achieve: potential-progress,
      guilt-per-session: (/ (* duration-minutes guilt-multiplier-val) u100)
    })
    
    (ok {
      skill: preferred-skill,
      time-available: duration-minutes,
      potential-progress: potential-progress,
      guilt-generated: (/ (* duration-minutes guilt-multiplier-val) u100),
      shame-level: (calculate-shame-level duration-minutes)
    })
  )
)

;; Generate personalized guilt report
(define-public (generate-guilt-report (user principal))
  (let (
    (user-data (unwrap! (map-get? user-stats { user: user }) ERR-SESSION-NOT-FOUND))
    (total-hours (/ (get total-minutes-wasted user-data) MINUTES-PER-HOUR))
    (productivity-index (calculate-productivity-index user))
  )
    (ok {
      total-sessions: (get total-sessions user-data),
      total-hours-wasted: total-hours,
      guilt-score: (get total-guilt-accumulated user-data),
      productivity-shame: (get productivity-shame-score user-data),
      potential-skills-mastered: (get skills-could-have-learned user-data),
      productivity-index: productivity-index,
      guilt-multiplier: (var-get guilt-multiplier)
    })
  )
)

;; Admin function to adjust guilt multiplier
(define-public (adjust-guilt-sensitivity (new-multiplier uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (and (>= new-multiplier u50) (<= new-multiplier u500)) ERR-INVALID-DURATION)
    (var-set guilt-multiplier new-multiplier)
    (ok new-multiplier)
  )
)

;; read only functions

;; Get viewing session details
(define-read-only (get-viewing-session (user principal) (session-id uint))
  (map-get? viewing-sessions { user: user, session-id: session-id })
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (map-get? user-stats { user: user })
)

;; Get skill learning opportunity
(define-read-only (get-skill-opportunity (user principal) (skill (string-ascii 20)))
  (map-get? skill-opportunities { user: user, skill: skill })
)

;; Calculate opportunity cost for given duration
(define-read-only (calculate-opportunity-cost (duration-minutes uint))
  (let (
    (hours (/ duration-minutes MINUTES-PER-HOUR))
    (base-cost (* hours u10)) ;; Base cost of $10 per hour
    (guilt-factor (var-get guilt-multiplier))
  )
    (/ (* base-cost guilt-factor) u100)
  )
)

;; Get global statistics
(define-read-only (get-global-stats)
  {
    total-sessions: (var-get total-sessions),
    total-wasted-hours: (var-get total-wasted-hours),
    current-guilt-multiplier: (var-get guilt-multiplier)
  }
)

;; private functions

;; Calculate guilt score based on duration and content type
(define-private (calculate-guilt-score
  (duration-minutes uint)
  (content-type (string-ascii 50)))
  (let (
    (base-guilt (* duration-minutes u2))
    (content-multiplier (get-content-guilt-multiplier content-type))
    (time-multiplier (if (> duration-minutes u180) u150 u100)) ;; 50% more guilt for 3+ hour sessions
  )
    (/ (* (* base-guilt content-multiplier) time-multiplier) u10000)
  )
)

;; Get guilt multiplier based on content type
(define-private (get-content-guilt-multiplier (content-type (string-ascii 50)))
  (if (is-eq content-type "reality-tv")
    u200  ;; Reality TV = 2x guilt
    (if (is-eq content-type "educational")
      u50   ;; Educational = 0.5x guilt
      (if (is-eq content-type "documentary")
        u75   ;; Documentary = 0.75x guilt
        u100  ;; Everything else = 1x guilt
      )
    )
  )
)

;; Calculate how many skills could have been learned
(define-private (calculate-skills-missed (duration-minutes uint))
  (let (
    (basic-skills (/ duration-minutes BASIC-SKILL-MINUTES))
    (intermediate-skills (/ duration-minutes INTERMEDIATE-SKILL-MINUTES))
    (advanced-skills (/ duration-minutes ADVANCED-SKILL-MINUTES))
  )
    {
      basic: basic-skills,
      intermediate: intermediate-skills,
      advanced: advanced-skills,
      total: (+ basic-skills intermediate-skills advanced-skills)
    }
  )
)

;; Get skill learning rate for specific skill
(define-private (get-skill-rate (skill (string-ascii 20)))
  (if (is-eq skill "language") u45
    (if (is-eq skill "programming") u90
      (if (is-eq skill "cooking") u30
        (if (is-eq skill "fitness") u60
          (if (is-eq skill "music") u120
            (if (is-eq skill "art") u75
              (if (is-eq skill "writing") u40
                (if (is-eq skill "reading") u25
                  u60  ;; default rate
                )
              )
            )
          )
        )
      )
    )
  )
)

;; Update user statistics
(define-private (update-user-stats
  (user principal)
  (duration-minutes uint)
  (guilt-score uint))
  (let (
    (current-stats (default-to 
      { total-sessions: u0, total-minutes-wasted: u0, total-guilt-accumulated: u0, 
        skills-could-have-learned: u0, productivity-shame-score: u0 }
      (map-get? user-stats { user: user })
    ))
    (skills-missed (get total (calculate-skills-missed duration-minutes)))
    (new-shame-score (+ (get productivity-shame-score current-stats) 
                       (calculate-shame-level duration-minutes)))
  )
    (map-set user-stats { user: user } {
      total-sessions: (+ (get total-sessions current-stats) u1),
      total-minutes-wasted: (+ (get total-minutes-wasted current-stats) duration-minutes),
      total-guilt-accumulated: (+ (get total-guilt-accumulated current-stats) guilt-score),
      skills-could-have-learned: (+ (get skills-could-have-learned current-stats) skills-missed),
      productivity-shame-score: new-shame-score
    })
  )
)

;; Calculate shame level based on duration
(define-private (calculate-shame-level (duration-minutes uint))
  (if (< duration-minutes u60) u10      ;; Low shame for < 1 hour
    (if (< duration-minutes u180) u25   ;; Medium shame for 1-3 hours
      (if (< duration-minutes u360) u50 ;; High shame for 3-6 hours
        u100                            ;; Maximum shame for 6+ hours
      )
    )
  )
)

;; Calculate productivity index for user
(define-private (calculate-productivity-index (user principal))
  (match (map-get? user-stats { user: user })
    user-data
      (let (
        (total-minutes (get total-minutes-wasted user-data))
        (sessions (get total-sessions user-data))
        (avg-session-length (if (> sessions u0) (/ total-minutes sessions) u0))
      )
        (if (< avg-session-length u90) u80  ;; Good productivity index
          (if (< avg-session-length u180) u60  ;; Average productivity
            (if (< avg-session-length u300) u40  ;; Poor productivity
              u20  ;; Very poor productivity
            )
          )
        )
      )
    u100  ;; Perfect score for users with no sessions
  )
)

;; CulinaryMastery
;; A recipe innovation and culinary achievement smart contract with flavor-based rewards

(define-non-fungible-token culinary-badge uint)
(define-non-fungible-token flavor-essence uint)

(define-map cooking-challenges 
    { challenge-id: uint } 
    { 
        recipe-theme: (string-ascii 50),
        start-date: uint,
        max-chefs: uint,
        current-chefs: uint,
        flavor-points: uint,
        cuisine-styles: (list 10 (string-ascii 20))
    }
)

(define-map chef-badges 
    { chef: principal } 
    { badges: (list 100 uint) }
)

(define-map chef-flavors
    { chef: principal }
    { 
        total-flavors: uint,
        used-flavors: uint,
        style-mastery: (list 10 uint)
    }
)

(define-map challenge-chefs
    { challenge-id: uint }
    { chefs: (list 1000 principal) }
)

(define-map cuisine-multipliers
    { cuisine-style: (string-ascii 20) }
    { multiplier-strength: uint }
)

(define-data-var badge-counter uint u0)
(define-data-var challenge-counter uint u0)

;; Error constants
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-CHALLENGE-CLOSED (err u101))
(define-constant ERR-ALREADY-PARTICIPATING (err u102))
(define-constant ERR-INSUFFICIENT-FLAVORS (err u103))
(define-constant ERR-FLAVOR-DISTRIBUTION-FAILED (err u104))
(define-constant ERR-INVALID-CHALLENGE-PARAMS (err u105))
(define-constant ERR-CUISINE-NOT-EXISTS (err u106))
(define-constant ERR-INVALID-CUISINE-STYLE (err u107))

;; Validation Constants
(define-constant MAX-RECIPE-THEME-LENGTH u50)
(define-constant MAX-CHEFS u1000)
(define-constant MAX-FLAVOR-POINTS u10000)
(define-constant MAX-CUISINE-STYLES u10)
(define-constant MAX-MULTIPLIER-STRENGTH u5)
(define-constant MAX-CUISINE-STYLE-LENGTH u20)

;; Administrative Functions

(define-public (set-cuisine-multiplier 
    (cuisine-style (string-ascii 20)) 
    (strength uint))
    (begin
        ;; Validate cuisine-style
        (asserts! 
            (and 
                (> (len cuisine-style) u0)
                (<= (len cuisine-style) MAX-CUISINE-STYLE-LENGTH))
            ERR-INVALID-CUISINE-STYLE)

        ;; Validate strength
        (asserts! 
            (and 
                (> strength u0)
                (<= strength MAX-MULTIPLIER-STRENGTH))
            ERR-INVALID-CHALLENGE-PARAMS)

        (try! (validate-head-chef))
        (map-set cuisine-multipliers 
            { cuisine-style: cuisine-style }
            { multiplier-strength: strength })
        (ok cuisine-style)))

(define-public (create-cooking-challenge 
    (recipe-theme (string-ascii 50)) 
    (start-date uint) 
    (max-chefs uint) 
    (flavor-points uint)
    (cuisine-styles (list 10 (string-ascii 20))))
    ;; Input validation
    (begin
        ;; Validate recipe theme length
        (asserts! 
            (and 
                (> (len recipe-theme) u0)
                (<= (len recipe-theme) MAX-RECIPE-THEME-LENGTH))
            ERR-INVALID-CHALLENGE-PARAMS)

        ;; Validate cuisine styles
        (asserts! 
            (<= (len cuisine-styles) MAX-CUISINE-STYLES) 
            ERR-INVALID-CHALLENGE-PARAMS)

        ;; Validate start date (ensure it's a future date)
        (asserts! (> start-date block-height) ERR-INVALID-CHALLENGE-PARAMS)

        ;; Validate max chefs
        (asserts! 
            (and 
                (> max-chefs u0)
                (<= max-chefs MAX-CHEFS))
            ERR-INVALID-CHALLENGE-PARAMS)

        ;; Validate flavor points
        (asserts! 
            (and 
                (> flavor-points u0)
                (<= flavor-points MAX-FLAVOR-POINTS))
            ERR-INVALID-CHALLENGE-PARAMS)

        ;; Proceed with challenge creation
        (let ((challenge-id (+ (var-get challenge-counter) u1)))
            (try! (validate-head-chef))
            (map-set cooking-challenges 
                { challenge-id: challenge-id }
                {
                    recipe-theme: recipe-theme,
                    start-date: start-date,
                    max-chefs: max-chefs,
                    current-chefs: u0,
                    flavor-points: flavor-points,
                    cuisine-styles: cuisine-styles
                })
            (var-set challenge-counter challenge-id)
            (ok challenge-id))))

(define-public (enter-cooking-challenge (challenge-id uint))
    (let ((challenge (unwrap! (map-get? cooking-challenges { challenge-id: challenge-id }) (err u404)))
          (current-count (get current-chefs challenge))
          (max-count (get max-chefs challenge)))
        
        ;; Check if challenge is full
        (asserts! (< current-count max-count) ERR-CHALLENGE-CLOSED)
        
        ;; Check if chef has already entered
        (asserts! (has-not-participated tx-sender challenge-id) ERR-ALREADY-PARTICIPATING)
        
        ;; Mint badge and calculate cuisine flavors
        (let ((badge-id (+ (var-get badge-counter) u1))
              (flavor-result (calculate-cuisine-flavors 
                  tx-sender 
                  (get flavor-points challenge) 
                  (get cuisine-styles challenge))))
            
            ;; Ensure flavors were distributed successfully
            (unwrap! flavor-result ERR-FLAVOR-DISTRIBUTION-FAILED)
            
            ;; Update badge counter
            (var-set badge-counter badge-id)
            
            ;; Mint NFT badge
            (try! (nft-mint? culinary-badge badge-id tx-sender))
            
            ;; Update chef badges
            (map-set chef-badges
                { chef: tx-sender }
                { badges: (append-badge (default-to (list) (get badges (map-get? chef-badges { chef: tx-sender }))) badge-id) })
            
            ;; Update challenge chefs
            (map-set cooking-challenges 
                { challenge-id: challenge-id }
                (merge challenge { current-chefs: (+ current-count u1) }))
            
            (ok badge-id))))

(define-public (consume-flavors (points uint))
    (let ((chef-info (unwrap! (map-get? chef-flavors { chef: tx-sender }) (err u404)))
          (available-flavors (- (get total-flavors chef-info) (get used-flavors chef-info))))
        
        ;; Check if chef has enough flavors
        (asserts! (>= available-flavors points) ERR-INSUFFICIENT-FLAVORS)
        
        ;; Update used flavors
        (map-set chef-flavors
            { chef: tx-sender }
            { 
                total-flavors: (get total-flavors chef-info),
                used-flavors: (+ (get used-flavors chef-info) points),
                style-mastery: (get style-mastery chef-info)
            })
        
        (ok points)))

;; Helper Functions

(define-private (validate-head-chef)
    (ok (asserts! (is-eq tx-sender contract-caller) ERR-UNAUTHORIZED-ACCESS)))

(define-private (has-not-participated (chef principal) (challenge-id uint))
    (is-none (index-of 
        (default-to (list) 
            (get chefs (map-get? challenge-chefs { challenge-id: challenge-id })))
        chef)))

(define-private (append-badge (badges (list 100 uint)) (badge-id uint))
    (unwrap! (as-max-len? (append badges badge-id) u100) badges))

(define-private (calculate-cuisine-flavors 
    (chef principal) 
    (base-flavors uint)
    (challenge-cuisines (list 10 (string-ascii 20))))
    (let ((current-flavors (default-to 
            { 
                total-flavors: u0, 
                used-flavors: u0, 
                style-mastery: (list) 
            } 
            (map-get? chef-flavors { chef: chef })))
          (cuisine-bonus (calculate-cuisine-bonus challenge-cuisines)))
        
        (map-set chef-flavors
            { chef: chef }
            {
                total-flavors: (+ 
                    (get total-flavors current-flavors) 
                    (* base-flavors (+ u1 cuisine-bonus))),
                used-flavors: (get used-flavors current-flavors),
                style-mastery: (append-mastery 
                    (get style-mastery current-flavors) 
                    cuisine-bonus)
            })
        (ok base-flavors)))

(define-private (calculate-cuisine-bonus (cuisines (list 10 (string-ascii 20))))
    (fold 
        + 
        (map get-cuisine-boost cuisines)
        u0))

(define-private (get-cuisine-boost (cuisine-style (string-ascii 20)))
    (default-to u0 
        (get multiplier-strength 
            (map-get? cuisine-multipliers { cuisine-style: cuisine-style }))))

(define-private (append-mastery 
    (masteries (list 10 uint)) 
    (boost uint))
    (unwrap! 
        (as-max-len? 
            (if (is-none (index-of masteries boost))
                (append masteries boost)
                masteries) 
            u10) 
        masteries))

;; Read-Only Functions

(define-read-only (get-chef-badges (chef principal))
    (map-get? chef-badges { chef: chef }))

(define-read-only (get-chef-flavors (chef principal))
    (map-get? chef-flavors { chef: chef }))

(define-read-only (get-challenge-details (challenge-id uint))
    (map-get? cooking-challenges { challenge-id: challenge-id }))

(define-read-only (get-cuisine-multiplier (cuisine-style (string-ascii 20)))
    (map-get? cuisine-multipliers { cuisine-style: cuisine-style }))
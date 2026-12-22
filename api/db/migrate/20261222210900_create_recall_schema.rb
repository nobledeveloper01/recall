class CreateRecallSchema < ActiveRecord::Migration[8.1]
  def change
    create_table :organisations do |t|
      t.string :name, null: false
      t.string :slug, null: false, index: { unique: true }
      t.timestamps
    end

    create_table :users do |t|
      t.references :organisation, null: false, foreign_key: true
      t.string :name, null: false
      t.string :email, null: false
      t.string :password_digest, null: false
      t.string :role, null: false, default: "learner"
      t.datetime :password_changed_at
      t.datetime :deactivated_at
      t.timestamps
      t.index [ :organisation_id, :email ], unique: true
    end

    create_table :courses do |t|
      t.references :organisation, null: false, foreign_key: true
      t.string :title, null: false
      t.string :slug, null: false
      t.text :summary
      t.datetime :published_at
      t.timestamps
      t.index [ :organisation_id, :slug ], unique: true
    end

    # Not "module": Module is a Ruby core class, and a model by that name
    # fights the language at every single reference.
    create_table :units do |t|
      t.references :course, null: false, foreign_key: true
      t.string :title, null: false
      t.integer :position, null: false, default: 0
      t.timestamps
      t.index [ :course_id, :position ]
    end

    create_table :lessons do |t|
      t.references :unit, null: false, foreign_key: true
      t.string :title, null: false
      t.text :body
      t.integer :position, null: false, default: 0
      t.timestamps
      t.index [ :unit_id, :position ]
    end

    # The atom the whole schedule acts on: one question, one answer.
    create_table :retrieval_items do |t|
      t.references :lesson, null: false, foreign_key: true
      t.text :prompt, null: false
      t.text :answer, null: false
      t.string :kind, null: false, default: "free_text"
      t.jsonb :choices, null: false, default: []
      t.integer :position, null: false, default: 0
      t.timestamps
      t.index [ :lesson_id, :position ]
    end

    create_table :cohorts do |t|
      t.references :organisation, null: false, foreign_key: true
      t.references :course, null: false, foreign_key: true
      t.references :coach, null: true, foreign_key: { to_table: :users }
      t.string :name, null: false
      t.date :starts_on, null: false
      t.timestamps
    end

    create_table :enrolments do |t|
      t.references :organisation, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.references :course, null: false, foreign_key: true
      t.references :cohort, null: true, foreign_key: true
      t.datetime :started_at, null: false
      t.datetime :completed_at
      t.timestamps
      t.index [ :user_id, :course_id ], unique: true
      t.index [ :organisation_id, :course_id ]
    end

    # One row per person per item. Read every time anybody opens the app.
    #
    # The due-queue index was measured rather than assumed, and the result was
    # not what I expected. At a realistic 100 schedules per learner the planner
    # ignores it entirely and uses the plain user_id index — 0.06ms — because
    # fetching a hundred rows and sorting them is cheaper than a composite
    # descent. It only starts winning at a volume one learner can barely reach:
    #
    #   40,000 schedules for one learner, with it:     0.76ms (index scan)
    #   the same query with it dropped:                7.64ms (sequential scan)
    #
    # Kept, because it costs little on write and is the difference between fine
    # and tenfold-worse at the top end. Worth knowing that the ceiling is low
    # by construction: the unique index below means a learner cannot hold more
    # schedules than there are distinct questions they have actually met.
    create_table :review_schedules do |t|
      t.references :organisation, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.references :retrieval_item, null: false, foreign_key: true
      t.date :next_due_on, null: false
      t.integer :interval_days, null: false, default: 0
      t.decimal :ease, null: false, default: 2.5, precision: 4, scale: 2
      t.integer :repetitions, null: false, default: 0
      t.integer :lapses, null: false, default: 0
      t.boolean :last_correct, null: false, default: false
      t.datetime :last_reviewed_at
      t.timestamps
      t.index [ :user_id, :retrieval_item_id ], unique: true
      t.index [ :organisation_id, :user_id, :next_due_on ],
              name: "index_review_schedules_on_due_queue"
    end

    # Append-only. Never updated, so the record of what somebody could recall
    # and when stays readable after the schedule has moved on.
    create_table :review_attempts do |t|
      t.references :organisation, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.references :retrieval_item, null: false, foreign_key: true
      t.boolean :correct, null: false
      t.integer :grade, null: false
      t.integer :interval_days_before, null: false, default: 0
      t.datetime :answered_at, null: false
      t.timestamps
      t.index [ :organisation_id, :user_id, :answered_at ]
      t.index [ :retrieval_item_id, :answered_at ]
    end
  end
end

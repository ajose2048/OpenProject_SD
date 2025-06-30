# frozen_string_literal: true

#-- copyright
# OpenProject is an open source project management software.
# Copyright (C) the OpenProject GmbH
#
# This program is free software; you can redistribute it and/or
# modify it under the terms of the GNU General Public License version 3.
#
# OpenProject is a fork of ChiliProject, which is a fork of Redmine. The copyright follows:
# Copyright (C) 2006-2013 Jean-Philippe Lang
# Copyright (C) 2010-2013 the ChiliProject Team
#
# This program is free software; you can redistribute it and/or
# modify it under the terms of the GNU General Public License
# as published by the Free Software Foundation; either version 2
# of the License, or (at your option) any later version.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with this program; if not, write to the Free Software
# Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston, MA  02110-1301, USA.
#
# See COPYRIGHT and LICENSE files for more details.
#++

require_relative "base"

class Tables::WorkPackages < Tables::Base
  # rubocop:disable Metrics/AbcSize
  def self.table(migration)
    create_table migration do |t|
      t.bigint :type_id, null: false
      t.belongs_to :project, null: false, foreign_key: true
      t.string :subject, default: "", null: false
      t.text :description
      t.date :due_date
      t.bigint :category_id
      t.bigint :status_id, null: false
      t.bigint :assigned_to_id
      t.bigint :priority_id, null: true
      t.bigint :version_id
      t.bigint :author_id, null: false
      t.integer :lock_version, default: 0, null: false
      t.integer :done_ratio, default: 0, null: false
      t.float :estimated_hours
      t.timestamps precision: nil, null: true
      t.date :start_date
      t.belongs_to :responsible
      t.float :derived_estimated_hours
      t.boolean :schedule_manually, default: false # rubocop:disable Rails/ThreeStateBooleanColumn
      t.bigint :parent_id, null: true, index: true
      t.integer :duration
      t.boolean :ignore_non_working_days, default: false, null: false

      t.index :type_id
      t.index :status_id
      t.index :category_id
      t.index :author_id
      t.index :assigned_to_id
      t.index :created_at
      t.index :version_id
      t.index :updated_at
      t.index %i[project_id updated_at]
      t.index :schedule_manually, where: :schedule_manually

      t.check_constraint "due_date >= start_date", name: "work_packages_due_larger_start_date"
    end
  end
  # rubocop:enable Metrics/AbcSize
end

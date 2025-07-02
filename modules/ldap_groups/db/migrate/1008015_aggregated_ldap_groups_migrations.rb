# frozen_string_literal: true

# -- copyright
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
# ++

require Rails.root.join("db/migrate/migration_utils/migration_squasher").to_s
# This migration aggregates the migrations detailed in MIGRATION_FILES
class AggregatedLdapGroupsMigrations < ActiveRecord::Migration[8.0]
  MIGRATION_FILES = %w[
    20180125082205_add_ldap_synchronized_groups
    20200420122713_make_synchronized_group_dn
    20200420133116_add_synchronized_filters
    20200427082928_ldap_groups_timestamp
    20210219092709_move_base_dn_into_filters
  ].freeze

  def up # rubocop:disable Metrics/AbcSize
    Migration::MigrationSquasher.squash(migrations) do
      create_table :ldap_groups_memberships do |t|
        t.references :user
        t.references :group

        t.timestamps precision: nil, default: -> { "CURRENT_TIMESTAMP" }
        t.index %i[user_id group_id],
                unique: true
      end

      create_table :ldap_groups_synchronized_filters do |t|
        t.string :name
        t.string :group_name_attribute
        t.string :filter_string
        t.references :ldap_auth_source

        t.timestamps precision: nil, default: -> { "CURRENT_TIMESTAMP" }

        t.text :base_dn, null: true
        t.boolean :sync_users, null: false, default: false
      end

      create_table :ldap_groups_synchronized_groups do |t|
        t.references :group
        t.references :ldap_auth_source

        t.timestamps precision: nil, default: -> { "CURRENT_TIMESTAMP" }

        t.text :dn
        t.integer :users_count, default: 0, null: false
        t.belongs_to :filter, foreign_key: { to_table: :ldap_groups_synchronized_filters }
        t.boolean :sync_users, null: false, default: false
      end
    end
  end

  def down
    drop_table :ldap_groups_synchronized_groups
    drop_table :ldap_groups_memberships
    drop_table :ldap_groups_synchronized_filters
  end

  def migrations
    MIGRATION_FILES.map do |m|
      m.gsub(/_.*\z/, "")
    end
  end
end

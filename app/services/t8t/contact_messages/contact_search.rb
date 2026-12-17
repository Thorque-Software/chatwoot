class T8t::ContactMessages::ContactSearch
  LIMIT = 50

  def initialize(account:, query:)
    @account = account
    @query = query.to_s.strip
  end

  def perform
    scope = @account.contacts.where.not(phone_number: [nil, '']).where.not(phone_number: '')
    if @query.present?
      pattern = "%#{ActiveRecord::Base.sanitize_sql_like(@query)}%"
      scope = scope.where('name ILIKE :query OR phone_number ILIKE :query', query: pattern)
    end
    scope.order(Arel.sql('LOWER(name) ASC')).limit(LIMIT).to_a
  end
end

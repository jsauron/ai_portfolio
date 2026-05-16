---
name: rails-architecture
description: Définit et applique une architecture Rails propre avec Services Objects, Query Objects, Presenters, Fat Model Skinny Controller, concerns et SRP. Use when the user asks for Rails architecture guidance, refactoring controller/model logic, app/services structure, app/queries structure, or Rails conventions.
disable-model-invocation: true
---

# Rails Architecture

## Scope

Use this skill to design, review, or refactor Rails code toward maintainable architecture and clear responsibilities.

## Core Principles

- Services Objects
- Query Objects
- Presenters
- Fat Model Skinny Controller
- concerns
- SRP
- conventions Rails
- structure app/services
- structure app/queries

## Architecture Rules

1. Keep controllers thin:
   - accept request params
   - authorize/authenticate
   - delegate business logic to service objects
   - render response

2. Apply SRP everywhere:
   - one class = one responsibility
   - one public method per service object when possible (often `call`)
   - extract shared behavior into concerns only when truly cross-cutting

3. Respect Fat Model Skinny Controller without creating God Models:
   - keep domain invariants and simple domain behavior in models
   - move orchestration, external API calls, and complex workflows to services

4. Use Query Objects for non-trivial data retrieval:
   - isolate complex filtering, joins, sorting, aggregations
   - keep AR query composition readable and testable

5. Use Presenters for display logic:
   - formatting, labels, view-facing computed fields
   - no business rules inside views

## Conventions

- Ruby style: snake_case, 2 spaces, expressive method names
- Prefer early returns to reduce nesting
- Favor explicit names over abbreviations
- Keep methods short and intention-revealing
- Add tests for services, queries, and critical model behavior

## structure app/services

Recommended layout:

```text
app/services/
  shopping_recommendation_service.rb
  benchmark_comparison_service.rb
  llm_query_service.rb
  llm/
    github_models_client.rb
```

Guidelines:
- Name classes with `SomethingService`
- Expose a clear entrypoint (`call`)
- Keep side effects explicit
- Handle external errors/timeouts with safe fallbacks

## structure app/queries

Recommended layout:

```text
app/queries/
  products/
    available_products_query.rb
  benchmarks/
    benchmark_candidates_query.rb
```

Guidelines:
- Name classes with `SomethingQuery`
- Return `ActiveRecord::Relation` when possible
- Keep query composition chainable and easy to read
- Avoid embedding SQL in controllers

## Quick Review Checklist

- Controller only orchestrates HTTP flow
- Business logic is in service/model, not controller
- Complex SQL-like logic is in query objects
- Display logic is in presenters, not views/controllers
- Shared reusable logic is in concerns with narrow scope
- Each class/method follows SRP

## Enforcement Defaults

- Service objects must inherit from `BaseService` when possible
- Query objects must inherit from `BaseQuery` when possible
- Presenters must inherit from `ApplicationPresenter`
- New complex business flow in controller: reject and extract to service
- New complex ActiveRecord chain in controller/model: extract to query object
- Any formatter/helper-like logic in views/helpers: move to presenter

## Template: BaseService

```ruby
# frozen_string_literal: true

class BaseService
  def self.call(...)
    new(...).call
  end
end
```

### Service template

```ruby
# frozen_string_literal: true

class ExampleService < BaseService
  def initialize(user:, params:)
    @user = user
    @params = params
  end

  def call
    return failure(:unauthorized) unless allowed?

    perform
  rescue StandardError => e
    Rails.logger.error("[ExampleService] #{e.class}: #{e.message}")
    failure(:unexpected_error)
  end

  private

  attr_reader :user, :params

  def allowed?
    user.present?
  end

  def perform
    # business logic only
    success(data: {})
  end

  def success(data: {})
    { ok: true, data: data }
  end

  def failure(code)
    { ok: false, error: code }
  end
end
```

## Template: BaseQuery

```ruby
# frozen_string_literal: true

class BaseQuery
  def self.call(...)
    new(...).call
  end

  private

  def relation_for(model_class)
    model_class.all
  end
end
```

### Query template

```ruby
# frozen_string_literal: true

class AvailableProductsQuery < BaseQuery
  def initialize(scope: Product.all, category: nil, min_price: nil, max_price: nil)
    @scope = scope
    @category = category
    @min_price = min_price
    @max_price = max_price
  end

  def call
    scoped = scope.includes(:brand)
    scoped = scoped.where(category: category) if category.present?
    scoped = scoped.where("price_cents >= ?", min_price) if min_price.present?
    scoped = scoped.where("price_cents <= ?", max_price) if max_price.present?
    scoped.order(created_at: :desc)
  end

  private

  attr_reader :scope, :category, :min_price, :max_price
end
```

## Template: ApplicationPresenter

```ruby
# frozen_string_literal: true

class ApplicationPresenter
  def initialize(record, view_context: nil)
    @record = record
    @view_context = view_context
  end

  private

  attr_reader :record, :view_context
end
```

### Presenter template

```ruby
# frozen_string_literal: true

class ProductPresenter < ApplicationPresenter
  def title
    record.name.to_s
  end

  def formatted_price
    return "-" if record.price_cents.blank?

    format("%.2f EUR", record.price_cents / 100.0)
  end

  def stock_badge
    record.in_stock? ? "In stock" : "Out of stock"
  end
end
```

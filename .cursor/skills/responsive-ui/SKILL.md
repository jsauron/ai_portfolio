---
name: responsive-ui
description: Construit et revoit des interfaces SCSS responsive avec approche mobile-first, breakpoints, BEM, variables SCSS, touch targets, responsive tables, layouts, spacing et cartes/formulaires propres. Use when implementing or reviewing responsive UI, SCSS architecture, component styles, or mobile/tablet/desktop behavior.
disable-model-invocation: true
---

# Responsive UI

## Scope

Use this skill to implement or review SCSS UI with consistent responsive behavior and clean component structure.

## Core Requirements

- mobile-first
- breakpoints
- BEM
- SCSS variables
- touch targets
- responsive tables
- layouts
- spacing
- clean cards/forms

## Breakpoints

Use these defaults:

- Mobile: `< 768px` (base styles, no media query)
- Tablet: `768px - 1024px`
- Desktop: `> 1024px`

## SCSS Structure Rules

1. mobile-first:
   - Write base styles for small screens first.
   - Add `@media (min-width: ...)` only to enhance for larger screens.

2. BEM:
   - Use `block`, `block__element`, `block--modifier`.
   - Avoid deep selector nesting and avoid styling by DOM position.

3. SCSS variables:
   - Use tokens for colors, spacing, radius, shadows, and breakpoints.
   - Avoid hard-coded values when a token can be reused.

4. layouts:
   - Mobile defaults to one column.
   - Tablet max two columns for dense grids.
   - Desktop can expand columns according to container width.

5. spacing:
   - Keep vertical rhythm consistent with spacing tokens.
   - Reduce paddings/gaps on mobile, scale up on tablet/desktop.

6. touch targets:
   - Interactive elements must be at least `44px x 44px`.
   - Keep enough spacing between tappable controls.

7. responsive tables:
   - Prefer horizontal scroll wrappers (`overflow-x: auto`) when table structure must stay tabular.
   - For narrow screens, allow stacked card fallback when readability is better.

8. clean cards/forms:
   - Cards: clear hierarchy (title, meta, actions), consistent radius/shadow.
   - Forms: labels always visible, controls full-width on mobile, aligned groups on larger screens.

## Default Tokens Template

```scss
$bp-tablet: 768px;
$bp-desktop: 1024px;

$space-1: 0.25rem;
$space-2: 0.5rem;
$space-3: 0.75rem;
$space-4: 1rem;
$space-6: 1.5rem;
$space-8: 2rem;

$radius-md: 0.75rem;
```

## Responsive Component Pattern

```scss
.product-card {
  display: grid;
  gap: $space-3;
  padding: $space-4;
  border-radius: $radius-md;

  &__actions {
    display: grid;
    gap: $space-2;
  }

  &__button {
    min-height: 44px;
    width: 100%;
  }

  @media (min-width: $bp-tablet) {
    gap: $space-4;
    grid-template-columns: 1fr auto;

    &__actions {
      width: auto;
    }

    &__button {
      width: auto;
    }
  }
}
```

## Review Checklist

- Base style works on mobile without media queries
- Breakpoints follow `768px` and `1024px` defaults
- BEM naming is consistent and readable
- Variables are used instead of repeated raw values
- Touch targets meet minimum size
- Tables remain usable on small screens
- Layout shifts from 1 column to 2+ progressively
- Cards/forms stay clean, readable, and aligned

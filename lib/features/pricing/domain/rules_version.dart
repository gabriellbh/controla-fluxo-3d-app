/// Versão das fórmulas, igual à do web. Mudança de fórmula aumenta o número.
const pricingRulesVersion = 1;

/// Registro de uma versão mais nova pode ser consultado, não recalculado.
bool canRecalculate(int savedVersion) => savedVersion <= pricingRulesVersion;

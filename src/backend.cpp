#include "backend.h"

#include "recipes.h"

#include <QRandomGenerator>
#include <cmath>

namespace {

// The daily share of the target each meal gets, and the activity multipliers
// of the Mifflin-St Jeor equation.
const double kBudgets[4] = {0.25, 0.35, 0.30, 0.10};
const double kActivityFactors[5] = {1.2, 1.375, 1.55, 1.725, 1.9};

// One kg of body fat is about 7700 kcal.
constexpr double kKcalPerKg = 7700.0;

} // namespace

Backend::Backend(QObject *parent) : QObject(parent) {}

QVariantMap Backend::recipe() const {
    if (m_selectedMeal < 0 || m_selectedMeal >= m_meals.size())
        return {};
    return m_meals.at(m_selectedMeal).toMap();
}

void Backend::setSelectedMeal(int index) {
    if (m_selectedMeal == index)
        return;
    m_selectedMeal = index;
    emit recipeChanged();
}

void Backend::calculate() {
    const bool plausible = m_currentWeight >= kMinWeight && m_currentWeight <= kMaxWeight
                           && m_goalWeight >= kMinWeight && m_goalWeight <= kMaxWeight
                           && m_weeks >= kMinWeeks && m_weeks <= kMaxWeeks && m_age >= kMinAge && m_age <= kMaxAge
                           && m_heightCm >= kMinHeight && m_heightCm <= kMaxHeight;
    if (!plausible) {
        m_valid = false;
        m_picks.fill(-1);
        m_meals.clear();
        m_selectedMeal = -1;
        emit planChanged();
        emit recipeChanged();
        return;
    }

    // Mifflin-St Jeor basal metabolic rate, times the activity factor.
    const double bmr = 10.0 * m_currentWeight + 6.25 * m_heightCm - 5.0 * m_age + (m_sex == 1 ? -161.0 : 5.0);
    const double tdee = bmr * kActivityFactors[qBound(0, m_activity, 4)];

    // The goal spread over the timeframe: 7700 kcal per kg, per day.
    const double wanted = tdee + (m_goalWeight - m_currentWeight) * kKcalPerKg / (m_weeks * 7.0);

    // Safety caps: a deficit of at most a quarter of maintenance (and 1000
    // kcal), a floor of calories, and a surplus capped for lean gain. An
    // aggressive goal is softened, never followed into a crash diet.
    const double maxDeficit = qMin(0.25 * tdee, 1000.0);
    const double floorKcal = m_sex == 1 ? 1200.0 : 1500.0;
    const double target = qBound(qMax(floorKcal, tdee - maxDeficit), wanted, tdee + 500.0);
    m_capped = std::abs(target - wanted) > 0.5;

    m_valid = true;
    m_maintenanceCalories = qRound(tdee);
    m_targetCalories = qRound(target);
    m_weeklyRate = (target - tdee) * 7.0 / kKcalPerKg;

    // Macros: 1.8 g of protein per kg of body weight, 28% of the calories
    // from fat, and the rest carbohydrates.
    m_proteinGrams = qRound(1.8 * m_currentWeight);
    m_fatGrams = qRound(0.28 * target / 9.0);
    m_carbsGrams = qMax(0, qRound((target - 4.0 * m_proteinGrams - 9.0 * m_fatGrams) / 4.0));

    pickMeals(false);
}

void Backend::shuffle() {
    if (m_valid)
        pickMeals(true);
}

void Backend::retranslate() {
    if (m_valid)
        rebuildMeals();
}

void Backend::pickMeals(bool random) {
    const QVector<Recipe> all = RecipeBook::all();
    for (int meal = 0; meal < 4; ++meal) {
        QVector<int> candidates;
        for (int i = 0; i < all.size(); ++i)
            if (static_cast<int>(all[i].meal) == meal)
                candidates << i;
        if (candidates.isEmpty()) {
            m_picks[meal] = -1;
            continue;
        }
        if (random) {
            m_picks[meal] = candidates.at(QRandomGenerator::global()->bounded(candidates.size()));
            continue;
        }
        // The first plan picks the recipe closest to the meal's budget.
        const double want = m_targetCalories * kBudgets[meal];
        int best = candidates.first();
        double bestDiff = std::abs(all[best].calories - want);
        for (int c : candidates) {
            const double diff = std::abs(all[c].calories - want);
            if (diff < bestDiff) {
                bestDiff = diff;
                best = c;
            }
        }
        m_picks[meal] = best;
    }
    rebuildMeals();
}

void Backend::rebuildMeals() {
    m_meals.clear();
    for (int meal = 0; meal < 4; ++meal)
        if (m_picks.value(meal, -1) >= 0)
            m_meals << mealMap(meal);
    if (m_selectedMeal >= m_meals.size())
        m_selectedMeal = m_meals.isEmpty() ? -1 : m_meals.size() - 1;
    emit planChanged();
    emit recipeChanged();
}

QVariantMap Backend::mealMap(int mealIndex) const {
    const int index = m_picks.value(mealIndex, -1);
    if (index < 0)
        return {};
    const QVector<Recipe> all = RecipeBook::all();
    if (index >= all.size())
        return {};
    const Recipe &r = all.at(index);
    QVariantMap map;
    map["mealType"] = mealIndex;
    map["name"] = r.name;
    map["calories"] = r.calories;
    map["protein"] = r.protein;
    map["carbs"] = r.carbs;
    map["fat"] = r.fat;
    map["minutes"] = r.minutes;
    map["ingredients"] = r.ingredients;
    map["steps"] = r.steps;
    return map;
}
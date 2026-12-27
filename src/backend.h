#pragma once

#include <QObject>
#include <QVariantList>
#include <QVariantMap>
#include <QVector>

// Turns a weight goal and a timeframe into a daily calorie target and a day
// of simple recipes. The math is Mifflin-St Jeor for the maintenance calories
// and 7700 kcal per kg of body fat for the goal, with safety caps so an
// aggressive goal is softened rather than followed into a crash diet.
class Backend : public QObject {
    Q_OBJECT

    // Inputs
    Q_PROPERTY(double currentWeight READ currentWeight WRITE setCurrentWeight NOTIFY inputsChanged)
    Q_PROPERTY(double goalWeight READ goalWeight WRITE setGoalWeight NOTIFY inputsChanged)
    Q_PROPERTY(int weeks READ weeks WRITE setWeeks NOTIFY inputsChanged)
    Q_PROPERTY(int age READ age WRITE setAge NOTIFY inputsChanged)
    Q_PROPERTY(int heightCm READ heightCm WRITE setHeightCm NOTIFY inputsChanged)
    Q_PROPERTY(int sex READ sex WRITE setSex NOTIFY inputsChanged) // 0 male, 1 female
    Q_PROPERTY(int activity READ activity WRITE setActivity NOTIFY inputsChanged)

    // Results
    Q_PROPERTY(bool valid READ valid NOTIFY planChanged)
    Q_PROPERTY(int targetCalories READ targetCalories NOTIFY planChanged)
    Q_PROPERTY(int maintenanceCalories READ maintenanceCalories NOTIFY planChanged)
    Q_PROPERTY(int proteinGrams READ proteinGrams NOTIFY planChanged)
    Q_PROPERTY(int carbsGrams READ carbsGrams NOTIFY planChanged)
    Q_PROPERTY(int fatGrams READ fatGrams NOTIFY planChanged)
    Q_PROPERTY(double weeklyRate READ weeklyRate NOTIFY planChanged) // kg/week, negative = loss
    Q_PROPERTY(bool capped READ capped NOTIFY planChanged)
    Q_PROPERTY(QVariantList meals READ meals NOTIFY planChanged)
    Q_PROPERTY(int selectedMeal READ selectedMeal WRITE setSelectedMeal NOTIFY recipeChanged)
    Q_PROPERTY(QVariantMap recipe READ recipe NOTIFY recipeChanged)

public:
    explicit Backend(QObject *parent = nullptr);

    double currentWeight() const { return m_currentWeight; }
    double goalWeight() const { return m_goalWeight; }
    int weeks() const { return m_weeks; }
    int age() const { return m_age; }
    int heightCm() const { return m_heightCm; }
    int sex() const { return m_sex; }
    int activity() const { return m_activity; }

    void setCurrentWeight(double v) { m_currentWeight = v; emit inputsChanged(); }
    void setGoalWeight(double v) { m_goalWeight = v; emit inputsChanged(); }
    void setWeeks(int v) { m_weeks = v; emit inputsChanged(); }
    void setAge(int v) { m_age = v; emit inputsChanged(); }
    void setHeightCm(int v) { m_heightCm = v; emit inputsChanged(); }
    void setSex(int v) { m_sex = v; emit inputsChanged(); }
    void setActivity(int v) { m_activity = v; emit inputsChanged(); }

    bool valid() const { return m_valid; }
    int targetCalories() const { return m_targetCalories; }
    int maintenanceCalories() const { return m_maintenanceCalories; }
    int proteinGrams() const { return m_proteinGrams; }
    int carbsGrams() const { return m_carbsGrams; }
    int fatGrams() const { return m_fatGrams; }
    double weeklyRate() const { return m_weeklyRate; }
    bool capped() const { return m_capped; }
    QVariantList meals() const { return m_meals; }
    int selectedMeal() const { return m_selectedMeal; }
    QVariantMap recipe() const;

    void setSelectedMeal(int index);

    Q_INVOKABLE void calculate();
    Q_INVOKABLE void shuffle();

    // Rebuilds the meal snapshots so tr() strings follow a language switch.
    void retranslate();

signals:
    void inputsChanged();
    void planChanged();
    void recipeChanged();

private:
    QVariantMap mealMap(int mealIndex) const;
    void pickMeals(bool random);
    void rebuildMeals();

    // Plausible input ranges; anything outside is rejected.
    static constexpr double kMinWeight = 30, kMaxWeight = 300;
    static constexpr int kMinWeeks = 1, kMaxWeeks = 52;
    static constexpr int kMinAge = 14, kMaxAge = 100;
    static constexpr int kMinHeight = 120, kMaxHeight = 230;

    double m_currentWeight = 80;
    double m_goalWeight = 75;
    int m_weeks = 8;
    int m_age = 30;
    int m_heightCm = 175;
    int m_sex = 0;
    int m_activity = 1;

    bool m_valid = false;
    int m_targetCalories = 0;
    int m_maintenanceCalories = 0;
    int m_proteinGrams = 0;
    int m_carbsGrams = 0;
    int m_fatGrams = 0;
    double m_weeklyRate = 0;
    bool m_capped = false;

    // One recipe index per meal type (breakfast, lunch, dinner, snack),
    // -1 when a meal type has no recipe.
    QVector<int> m_picks{-1, -1, -1, -1};
    QVariantList m_meals;
    int m_selectedMeal = -1;
};
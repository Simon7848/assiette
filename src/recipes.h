#pragma once

#include <QObject>
#include <QString>
#include <QStringList>
#include <QVector>

enum class MealType { Breakfast = 0, Lunch, Dinner, Snack, MealTypeCount };

struct Recipe {
    MealType meal = MealType::Breakfast;
    QString name;
    int calories = 0; // per serving, kcal
    int protein = 0;  // grams
    int carbs = 0;
    int fat = 0;
    int minutes = 0;
    QStringList ingredients;
    QStringList steps;
};

// The recipe book, built with tr() so every string is translatable. Built
// fresh on each all() call, so a language switch needs no cache invalidation;
// the Backend rebuilds its snapshots when the Translator changes.
class RecipeBook : public QObject {
    Q_OBJECT

public:
    explicit RecipeBook(QObject *parent = nullptr) : QObject(parent) {}

    static QVector<Recipe> all();
};
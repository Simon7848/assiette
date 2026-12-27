import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

ApplicationWindow {
    id: win
    width: 960
    height: 680
    minimumWidth: 640
    minimumHeight: 460
    visible: true
    title: "Assiette"
    color: theme.background

    Material.theme: theme.light ? Material.Light : Material.Dark
    Material.accent: theme.accent
    Material.background: theme.background
    Material.foreground: theme.foreground

    readonly property bool rightToLeft: Qt.application.layoutDirection === Qt.RightToLeft

    // Soft fills derived from the live palette, so cards read on any theme.
    readonly property color accentSoft: Qt.rgba(theme.accent.r, theme.accent.g, theme.accent.b, 0.16)
    readonly property color baseSoft: Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.06)

    // One property drives the whole mode: 0 = the form, 1 = the plan.
    property int mode: 0

    Shortcut { sequence: "F1"; onActivated: help.opened ? help.close() : help.open() }
    Shortcut { sequence: "Escape"; enabled: help.opened; onActivated: help.close() }
    Shortcut { sequence: "Ctrl+Q"; onActivated: Qt.quit() }

    Item {
        anchors.fill: parent
        LayoutMirroring.enabled: win.rightToLeft
        LayoutMirroring.childrenInherit: true

        StackLayout {
            anchors.fill: parent
            currentIndex: win.mode

            // ---- The form ------------------------------------------------
            Item {
                objectName: "formPage"

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 24
                    spacing: 16

                    Label {
                        text: qsTr("Your plate, your numbers")
                        font.pixelSize: 26
                        font.bold: true
                        color: theme.foreground
                    }
                    Label {
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                        text: qsTr("Set a weight goal and a timeframe. Assiette works out your daily "
                                   + "calorie target and builds a day of simple meals around it.")
                        color: theme.foreground
                        opacity: 0.7
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        columns: 2
                        columnSpacing: 24
                        rowSpacing: 12

                        Label { text: qsTr("Current weight (kg)") }
                        DoubleSpinBox {
                            objectName: "currentWeight"
                            from: 30; to: 300; stepSize: 0.5; decimals: 1; editable: true
                            value: backend.currentWeight
                            onValueModified: backend.currentWeight = value
                            Layout.fillWidth: true
                        }

                        Label { text: qsTr("Goal weight (kg)") }
                        DoubleSpinBox {
                            objectName: "goalWeight"
                            from: 30; to: 300; stepSize: 0.5; decimals: 1; editable: true
                            value: backend.goalWeight
                            onValueModified: backend.goalWeight = value
                            Layout.fillWidth: true
                        }

                        Label { text: qsTr("Timeframe (weeks)") }
                        SpinBox {
                            objectName: "weeks"
                            from: 1; to: 52; stepSize: 1
                            value: backend.weeks
                            onValueModified: backend.weeks = value
                            Layout.fillWidth: true
                        }

                        Label { text: qsTr("Age") }
                        SpinBox {
                            objectName: "age"
                            from: 14; to: 100; stepSize: 1
                            value: backend.age
                            onValueModified: backend.age = value
                            Layout.fillWidth: true
                        }

                        Label { text: qsTr("Height (cm)") }
                        SpinBox {
                            objectName: "heightCm"
                            from: 120; to: 230; stepSize: 1
                            value: backend.heightCm
                            onValueModified: backend.heightCm = value
                            Layout.fillWidth: true
                        }

                        Label { text: qsTr("Sex") }
                        ComboBox {
                            objectName: "sex"
                            model: [qsTr("Male"), qsTr("Female")]
                            currentIndex: backend.sex
                            onActivated: backend.sex = currentIndex
                            Layout.fillWidth: true
                        }

                        Label { text: qsTr("Activity") }
                        ComboBox {
                            objectName: "activity"
                            model: [qsTr("Sedentary"), qsTr("Lightly active"), qsTr("Moderately active"),
                                    qsTr("Very active"), qsTr("Athlete")]
                            currentIndex: backend.activity
                            onActivated: backend.activity = currentIndex
                            Layout.fillWidth: true
                        }
                    }

                    Item { Layout.fillHeight: true }

                    Button {
                        id: buildButton
                        objectName: "buildButton"
                        text: qsTr("Build my plan")
                        highlighted: true
                        font.pixelSize: 16
                        Material.roundedScale: theme.radius
                        focusPolicy: Qt.NoFocus
                        onClicked: {
                            backend.calculate();
                            if (backend.valid)
                                win.mode = 1;
                        }
                        // A highlighted button colors its caption by Material's own
                        // rule, so it can't read on every accent.
                        contentItem: Label {
                            text: buildButton.text
                            font: buildButton.font
                            color: theme.accentForeground
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                    }
                }
            }

            // ---- The plan ------------------------------------------------
            Item {
                objectName: "planPage"

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 24
                    spacing: 14

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 18

                        ColumnLayout {
                            spacing: 2
                            Label {
                                objectName: "target"
                                text: qsTr("%1 kcal / day").arg(backend.targetCalories)
                                font.pixelSize: 30
                                font.bold: true
                                color: theme.accent
                            }
                            Label {
                                text: qsTr("Maintenance is about %1 kcal").arg(backend.maintenanceCalories)
                                color: theme.foreground
                                opacity: 0.7
                            }
                            Label {
                                visible: backend.capped
                                Layout.fillWidth: true
                                wrapMode: Text.Wrap
                                text: qsTr("Your goal was softened to stay safe — aim for about %1 kg per week.")
                                      .arg(Math.abs(backend.weeklyRate).toFixed(1))
                                color: theme.foreground
                                opacity: 0.7
                                font.italic: true
                            }
                        }

                        Item { Layout.fillWidth: true }

                        Button {
                            objectName: "shuffleButton"
                            text: qsTr("Shuffle meals")
                            Material.roundedScale: theme.radius
                            focusPolicy: Qt.NoFocus
                            onClicked: backend.shuffle()
                        }
                        Button {
                            objectName: "backButton"
                            text: qsTr("Back")
                            Material.roundedScale: theme.radius
                            focusPolicy: Qt.NoFocus
                            onClicked: win.mode = 0
                        }
                    }

                    // Macros strip.
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 12

                        Repeater {
                            model: [
                                { label: qsTr("Protein"), value: backend.proteinGrams, unit: qsTr("g") },
                                { label: qsTr("Carbs"), value: backend.carbsGrams, unit: qsTr("g") },
                                { label: qsTr("Fat"), value: backend.fatGrams, unit: qsTr("g") }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                Layout.fillWidth: true
                                Layout.preferredHeight: 64
                                radius: theme.radius
                                color: win.accentSoft
                                ColumnLayout {
                                    anchors.centerIn: parent
                                    spacing: 0
                                    Label {
                                        Layout.alignment: Qt.AlignHCenter
                                        text: modelData.value + modelData.unit
                                        font.pixelSize: 20
                                        font.bold: true
                                        color: theme.foreground
                                    }
                                    Label {
                                        Layout.alignment: Qt.AlignHCenter
                                        text: modelData.label
                                        font.pixelSize: 12
                                        color: theme.foreground
                                        opacity: 0.7
                                    }
                                }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 14

                        // Meal list.
                        ListView {
                            id: mealList
                            objectName: "mealList"
                            Layout.preferredWidth: 300
                            Layout.fillHeight: true
                            clip: true
                            spacing: 8
                            model: backend.meals

                            delegate: Rectangle {
                                required property int index
                                property var meal: backend.meals[index]
                                width: mealList.width
                                height: 64
                                radius: theme.radius
                                color: backend.selectedMeal === index ? win.accentSoft : win.baseSoft
                                border.color: backend.selectedMeal === index ? theme.accent : "transparent"
                                border.width: 1

                                ColumnLayout {
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.margins: 12
                                    spacing: 2

                                    Label {
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                        text: meal.name
                                        font.bold: true
                                        color: theme.foreground
                                    }
                                    Label {
                                        text: qsTr("%1 kcal · %2 min").arg(meal.calories).arg(meal.minutes)
                                        font.pixelSize: 12
                                        color: theme.foreground
                                        opacity: 0.7
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: backend.selectedMeal = index
                                }
                            }

                            // Empty state.
                            Label {
                                anchors.centerIn: parent
                                visible: backend.meals.length === 0
                                text: qsTr("No meals yet. Build a plan first.")
                                color: theme.foreground
                                opacity: 0.6
                            }
                        }

                        // Recipe detail.
                        Rectangle {
                            objectName: "recipeDetail"
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: theme.radius
                            color: win.baseSoft

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 16
                                spacing: 8

                                Label {
                                    objectName: "recipeName"
                                    Layout.fillWidth: true
                                    wrapMode: Text.Wrap
                                    text: backend.recipe.name || qsTr("Pick a meal")
                                    font.pixelSize: 20
                                    font.bold: true
                                    color: theme.foreground
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 4
                                    visible: (backend.recipe.name || "") !== ""

                                    Label {
                                        text: qsTr("Ingredients")
                                        font.bold: true
                                        color: theme.foreground
                                    }
                                    Repeater {
                                        model: backend.recipe.ingredients || []
                                        delegate: Label {
                                            required property var modelData
                                            Layout.fillWidth: true
                                            wrapMode: Text.Wrap
                                            text: "• " + modelData
                                            color: theme.foreground
                                            opacity: 0.85
                                        }
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 4
                                    visible: (backend.recipe.name || "") !== ""

                                    Label {
                                        text: qsTr("Steps")
                                        font.bold: true
                                        color: theme.foreground
                                    }
                                    Repeater {
                                        model: backend.recipe.steps || []
                                        delegate: Label {
                                            required property int index
                                            required property var modelData
                                            Layout.fillWidth: true
                                            wrapMode: Text.Wrap
                                            text: (index + 1) + ". " + modelData
                                            color: theme.foreground
                                            opacity: 0.85
                                        }
                                    }
                                }

                                Item { Layout.fillHeight: true }

                                Label {
                                    Layout.fillWidth: true
                                    wrapMode: Text.Wrap
                                    text: qsTr("Not medical advice — adjust with a professional if unsure.")
                                    font.pixelSize: 11
                                    color: theme.foreground
                                    opacity: 0.5
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    Popup {
        id: help
        objectName: "help"
        anchors.centerIn: Overlay.overlay
        modal: true
        focus: true
        padding: 24
        background: Rectangle {
            color: theme.background
            border.color: theme.colors.selection
            radius: theme.radius
        }

        ColumnLayout {
            spacing: 8
            // A popup is not an Item and doesn't inherit the window's
            // mirroring, so its content opts in.
            LayoutMirroring.enabled: win.rightToLeft
            LayoutMirroring.childrenInherit: true

            Label {
                text: qsTr("Assiette")
                font.pixelSize: 18
                font.bold: true
                color: theme.foreground
            }
            Label {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                text: qsTr("Enter your numbers, build a plan, then pick a meal to see how to make it. "
                           + "Shuffle for a different day.")
                color: theme.foreground
                opacity: 0.8
            }
            Repeater {
                model: [
                    { keys: "F1", action: qsTr("Show or hide the shortcuts") },
                    { keys: "Ctrl+Q", action: qsTr("Quit") }
                ]
                delegate: RowLayout {
                    required property var modelData
                    spacing: 24

                    Label {
                        Layout.preferredWidth: 64
                        text: modelData.keys
                        color: theme.accent
                        font.bold: true
                    }
                    Label { text: modelData.action }
                }
            }
        }
    }
}
const navItems = document.querySelectorAll(".nav-item");
const tabPanels = document.querySelectorAll(".tab-panel");
const themeButtons = document.querySelectorAll(".theme-button");
const htmlElement = document.documentElement;
const systemTheme = window.matchMedia("(prefers-color-scheme: light)");
const themeStorageKey = "sd-report-theme";
const availableThemes = ["light", "dark", "auto"];

const translations = {
    panelNotFound: htmlElement.dataset.panelNotFound,
    themeSaveFailed: htmlElement.dataset.themeSaveFailed,
    themeLoadFailed: htmlElement.dataset.themeLoadFailed
};

let currentTheme = getSavedTheme();

applyTheme(currentTheme);
updateThemeButtons(currentTheme);

navItems.forEach(navItem => {
    navItem.addEventListener("click", e => {
        const tabId = e.currentTarget.dataset.tab;
        const selectedPanel = document.getElementById(tabId);

        if (!selectedPanel) {
            console.error(
                translations.panelNotFound.replace("{0}", () => tabId)
            );
            return;
        }

        navItems.forEach(btn => {
            btn.classList.remove("active");
        });

        tabPanels.forEach(tabPanel => {
            tabPanel.classList.remove("active");
        });

        navItem.classList.add("active");
        selectedPanel.classList.add("active");
    });
});

themeButtons.forEach(button => {
    button.addEventListener("click", e => {
        currentTheme = e.currentTarget.dataset.theme;

        applyTheme(currentTheme);
        saveTheme(currentTheme);
        updateThemeButtons(currentTheme);
    });
});

systemTheme.addEventListener("change", () => {
    if (currentTheme === "auto") {
        applyTheme("auto");
    }
});

function applyTheme(theme) {
    let changeValue;

    if (theme === "auto") {
        if (systemTheme.matches) {
            changeValue = "light";
        } else {
            changeValue = "dark";
        }
    } else {
        changeValue = theme;
    }

    htmlElement.dataset.theme = changeValue;
}

function saveTheme(theme) {
    try {
        localStorage.setItem(themeStorageKey, theme);
    } catch (error) {
        console.warn(translations.themeSaveFailed, error);
    }
}

function getSavedTheme() {
    try {
        const savedTheme = localStorage.getItem(themeStorageKey);

        if (availableThemes.includes(savedTheme)) {
            return savedTheme;
        }
    } catch (error) {
        console.warn(translations.themeLoadFailed, error);
    }

    return "auto";
}

function updateThemeButtons(theme) {
    themeButtons.forEach(button => {
        const isActive = button.dataset.theme === theme;

        button.classList.toggle("active", isActive);
        button.setAttribute("aria-pressed", String(isActive));
    });
}
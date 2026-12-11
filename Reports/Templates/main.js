const navItems = document.querySelectorAll(".nav-item");
const tabPanels = document.querySelectorAll(".tab-panel")

navItems.forEach(navItem => {
    navItem.addEventListener('click', e => {
        const tabId = e.currentTarget.dataset.tab;
        const selectedPanel = document.getElementById(tabId);
        if (!selectedPanel) {
            console.error(`Panneau introuvable : ${tabId}`);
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
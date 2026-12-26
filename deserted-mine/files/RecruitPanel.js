class RecruitPanel extends HeroPanel {
    constructor(scene, x, y) {
        super(scene, x, y);
        const styles = new TextStyles();
        this.abilityBook = new AbilityBook({});
        this.magicTitle = scene.add.text(x, y + 142, 'Spells and scrolls', styles.make(13, styles.gold));
        this.magic = scene.add.text(x, y + 160, '', styles.make(13, styles.pale));
    }

    show(hero, shownHp) {
        super.show(hero, shownHp);
        const magic = this.abilityBook.describeMagicOf(hero);
        this.magic.setText(magic);
        this.magicTitle.setVisible(magic !== '');
    }
}

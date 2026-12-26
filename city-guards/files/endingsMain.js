new Phaser.Game({
    type: Phaser.AUTO,
    parent: 'game',
    width: 1280,
    height: 720,
    backgroundColor: '#0a0f0d',
    scale: { mode: Phaser.Scale.FIT, autoCenter: Phaser.Scale.CENTER_BOTH },
    scene: [EndingsMenuScene, DealScene, BriefingScene, SewerScene, SewerFightScene, DuelScene, HideoutFightScene, AccusationScene, SquadFightScene, EndingScene],
    callbacks: {
        preBoot: game => {
            const caseFile = new CaseFile();
            caseFile.condemn(Math.random() < 0.5 ? 'andrzej' : 'maciek');
            caseFile.hasRunOut = true;
            caseFile.hasChased = true;
            game.registry.set('caseFile', caseFile);
        }
    }
});

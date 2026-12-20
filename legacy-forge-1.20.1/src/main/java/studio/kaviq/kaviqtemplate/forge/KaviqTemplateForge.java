package studio.kaviq.kaviqtemplate.forge;

import net.minecraftforge.fml.common.Mod;
import studio.kaviq.kaviqtemplate.KaviqTemplateCommon;

@Mod(KaviqTemplateCommon.MOD_ID)
public final class KaviqTemplateForge {

    public KaviqTemplateForge() {
        KaviqTemplateCommon.initialize("Forge");
    }
}
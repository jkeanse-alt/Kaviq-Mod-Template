package studio.kaviq.kaviqtemplate.neoforge;

import net.neoforged.fml.common.Mod;
import studio.kaviq.kaviqtemplate.KaviqTemplateCommon;

@Mod(KaviqTemplateCommon.MOD_ID)
public final class KaviqTemplateNeoForge {

    public KaviqTemplateNeoForge() {
        KaviqTemplateCommon.initialize("NeoForge");
    }
}
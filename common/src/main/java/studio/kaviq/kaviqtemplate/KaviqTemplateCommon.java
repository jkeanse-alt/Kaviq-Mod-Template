package studio.kaviq.kaviqtemplate;

public final class KaviqTemplateCommon {

    public static final String MOD_ID = "kaviqtemplate";
    public static final String MOD_NAME = "Kaviq Mod Template";

    private static final System.Logger LOGGER =
            System.getLogger(MOD_NAME);

    private KaviqTemplateCommon() {
    }

    public static void initialize(String platform) {
        LOGGER.log(
                System.Logger.Level.INFO,
                "Kaviq Mod Template initialized on " + platform
        );
    }
}
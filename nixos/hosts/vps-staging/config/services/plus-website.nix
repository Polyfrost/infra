{
    # Pointed at the staging backend
    custom.services.plus-website.instances."plus-website-staging" = {
        flakeInput = "plus-website-staging";

        backendUrl = "https://plus-staging.polyfrost.org";
    };
}

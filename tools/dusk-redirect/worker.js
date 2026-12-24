// Dusk is Lantern Jack now: every old link goes to the same page on the new address.
export default {
  fetch(request) {
    const url = new URL(request.url);
    url.hostname = "lanternjack.jaybulb.com";
    return Response.redirect(url.toString(), 301);
  },
};

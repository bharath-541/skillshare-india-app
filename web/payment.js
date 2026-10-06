// Checkout receives only the publishable key and the server-created order.
window.skillshareCheckout = async function(options) {
  if (!window.Razorpay) {
    await new Promise((resolve, reject) => {
      const script = document.createElement('script');
      script.src = 'https://checkout.razorpay.com/v1/checkout.js';
      script.onload = resolve;
      script.onerror = () => { script.remove(); reject(new Error('Checkout could not load')); };
      document.head.appendChild(script);
    });
  }
  return new Promise((resolve, reject) => {
    let completed = false;
    const checkout = new window.Razorpay({
      ...options,
      handler: function(response) { completed = true; resolve(response); },
      modal: {confirm_close: true, ondismiss: function() {
        if (!completed) reject(new Error('Checkout cancelled'));
      }},
    });
    checkout.open();
  });
};
